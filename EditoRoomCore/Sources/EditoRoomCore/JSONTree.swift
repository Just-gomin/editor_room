import Foundation

/// json을 접고 펼 수 있는 줄 목록으로 읽어요. 키 순서와 숫자 표기를 원본 그대로 지켜요.
public struct JSONTree: Equatable, Sendable {
    public enum Value: Equatable, Sendable {
        case object(count: Int)
        case array(count: Int)
        case string(String)
        case number(String)
        case bool(Bool)
        case null
    }

    /// 값 하나. `nodes`에 위에서 아래 순서로 들어 있어요.
    public struct Node: Equatable, Sendable, Identifiable {
        public let id: Int
        public let depth: Int
        /// 객체 안이면 키, 배열 안이면 순번
        public let label: String?
        public internal(set) var value: Value
        /// 이 값과 아래에 딸린 값이 끝나는 다음 자리
        public internal(set) var end: Int

        public var isExpandable: Bool { end > id + 1 }
    }

    public struct ParseError: Error, Equatable, Sendable {
        /// 문제가 있는 줄(1부터)
        public let line: Int
        /// 형식은 맞을 수 있지만 너무 깊거나 커서 읽지 않았는지
        public let isTooLarge: Bool

        public init(line: Int, isTooLarge: Bool = false) {
            self.line = line
            self.isTooLarge = isTooLarge
        }
    }

    public private(set) var nodes: [Node] = []

    /// 너무 깊거나 큰 파일에서 앱이 멈추지 않게 막는 한도
    static let maxDepth = 128
    static let maxNodes = 200_000

    public init(text: String) throws {
        var parser = Parser(bytes: Array(text.utf8))
        nodes = try parser.parse()
    }

    /// 접힌 값의 아래를 뺀, 지금 보여 줄 줄의 자리
    public func visibleIndices(collapsed: Set<Int>) -> [Int] {
        var result: [Int] = []
        var index = 0
        while index < nodes.count {
            result.append(index)
            index = collapsed.contains(index) ? nodes[index].end : index + 1
        }
        return result
    }

    /// 이 깊이부터 모두 접을 때 쓸 자리들
    public func expandable(fromDepth depth: Int) -> Set<Int> {
        Set(nodes.lazy.filter { $0.depth >= depth && $0.isExpandable }.map(\.id))
    }

    private struct Parser {
        let bytes: [UInt8]
        var index = 0
        var nodes: [Node] = []

        init(bytes: [UInt8]) {
            self.bytes = bytes
            if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { index = 3 }
        }

        mutating func parse() throws -> [Node] {
            try value(label: nil, depth: 0)
            skipSpace()
            guard index == bytes.count else { throw error() }
            return nodes
        }

        private var current: UInt8? { index < bytes.count ? bytes[index] : nil }

        private func error() -> ParseError {
            ParseError(line: 1 + bytes[..<min(index, bytes.count)].reduce(0) { $0 + ($1 == 0x0A ? 1 : 0) })
        }

        private mutating func skipSpace() {
            while let byte = current, byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0D { index += 1 }
        }

        private mutating func expect(_ character: Character) throws {
            guard current == character.asciiValue else { throw error() }
            index += 1
        }

        private mutating func value(label: String?, depth: Int) throws {
            skipSpace()
            guard let byte = current else { throw error() }
            guard depth < JSONTree.maxDepth, nodes.count < JSONTree.maxNodes else {
                throw ParseError(line: error().line, isTooLarge: true)
            }
            let id = nodes.count
            nodes.append(Node(id: id, depth: depth, label: label, value: .null, end: id + 1))
            switch byte {
            case UInt8(ascii: "{"):
                let count = try items(close: "}") { parser, _ in
                    let key = try parser.string()
                    parser.skipSpace()
                    try parser.expect(":")
                    try parser.value(label: key, depth: depth + 1)
                }
                nodes[id].value = .object(count: count)
            case UInt8(ascii: "["):
                let count = try items(close: "]") { parser, position in
                    try parser.value(label: String(position), depth: depth + 1)
                }
                nodes[id].value = .array(count: count)
            case UInt8(ascii: "\""):
                nodes[id].value = .string(try string())
            case UInt8(ascii: "t"):
                try word("true")
                nodes[id].value = .bool(true)
            case UInt8(ascii: "f"):
                try word("false")
                nodes[id].value = .bool(false)
            case UInt8(ascii: "n"):
                try word("null")
            default:
                nodes[id].value = .number(try number())
            }
            nodes[id].end = nodes.count
        }

        private mutating func items(close: Character, _ item: (inout Parser, Int) throws -> Void) throws -> Int {
            index += 1
            skipSpace()
            if current == close.asciiValue {
                index += 1
                return 0
            }
            var count = 0
            while true {
                skipSpace()
                try item(&self, count)
                count += 1
                skipSpace()
                if current == UInt8(ascii: ",") {
                    index += 1
                } else {
                    try expect(close)
                    return count
                }
            }
        }

        private mutating func word(_ text: String) throws {
            guard bytes[index...].starts(with: text.utf8) else { throw error() }
            index += text.utf8.count
        }

        private mutating func string() throws -> String {
            guard current == UInt8(ascii: "\"") else { throw error() }
            let start = index
            var hasEscape = false
            index += 1
            while let byte = current, byte != UInt8(ascii: "\"") {
                guard byte >= 0x20 else { throw error() }
                if byte == UInt8(ascii: "\\") {
                    hasEscape = true
                    index += 1
                }
                index += 1
            }
            guard current != nil else { throw error() }
            index += 1
            guard hasEscape else { return String(decoding: bytes[(start + 1)..<(index - 1)], as: UTF8.self) }
            // \n, \uD83D\uDE00 같은 표기는 시스템 해석기에 맡겨요.
            guard let text = try? JSONSerialization.jsonObject(with: Data(bytes[start..<index]), options: .fragmentsAllowed) as? String else {
                throw error()
            }
            return text
        }

        /// -12.5e+3 형식인지 확인하고 원본 글자를 그대로 돌려줘요.
        private mutating func number() throws -> String {
            let start = index
            if current == UInt8(ascii: "-") { index += 1 }
            if current == UInt8(ascii: "0") { index += 1 } else { try digits() }
            if current == UInt8(ascii: ".") {
                index += 1
                try digits()
            }
            if current == UInt8(ascii: "e") || current == UInt8(ascii: "E") {
                index += 1
                if current == UInt8(ascii: "+") || current == UInt8(ascii: "-") { index += 1 }
                try digits()
            }
            return String(decoding: bytes[start..<index], as: UTF8.self)
        }

        private mutating func digits() throws {
            let start = index
            while let byte = current, (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) { index += 1 }
            guard index > start else { throw error() }
        }
    }
}
