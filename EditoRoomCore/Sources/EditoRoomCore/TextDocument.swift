import Foundation

/// 열어 둔 텍스트 문서의 상태. 마지막으로 저장한 내용과 지금 내용을 같이 들고 있어요.
public struct TextDocument: Equatable, Sendable {
    public private(set) var savedText: String
    public var text: String
    public var encoding: TextEncoding
    public var lineEnding: LineEnding

    public init(decoded: DecodedText) {
        savedText = decoded.text
        text = decoded.text
        encoding = decoded.encoding
        lineEnding = decoded.lineEnding
    }

    /// 새 문서
    public init(text: String = "") {
        savedText = ""
        self.text = text
        encoding = .utf8
        lineEnding = .lf
    }

    public var isDirty: Bool { text != savedText }

    /// 저장 안 된 줄 수. 아주 큰 문서는 계산하지 않아요(nil).
    public var changedLineCount: Int? {
        guard isDirty else { return 0 }
        guard text.utf16.count + savedText.utf16.count < 400_000 else { return nil }
        let old = savedText.split(separator: "\n", omittingEmptySubsequences: false)
        let new = text.split(separator: "\n", omittingEmptySubsequences: false)
        var inserted = 0
        var removed = 0
        for change in new.difference(from: old) {
            switch change {
            case .insert: inserted += 1
            case .remove: removed += 1
            }
        }
        return max(inserted, removed)
    }

    public func encoded() throws -> Data {
        try TextCodec.encode(text, encoding: encoding, lineEnding: lineEnding)
    }

    public mutating func markSaved() {
        savedText = text
    }

    /// 백업에서 되살릴 때: 저장된 내용은 그대로 두고 편집 내용만 바꿔요.
    public mutating func restore(text: String) {
        self.text = text
    }

    /// 1부터 세는 행·열. offset은 UTF-16 기준(텍스트 뷰 선택 위치).
    public static func position(in text: String, utf16Offset: Int) -> (line: Int, column: Int) {
        let ns = text as NSString
        let offset = min(max(0, utf16Offset), ns.length)
        var line = 1
        var lineStart = 0
        var searchRange = NSRange(location: 0, length: offset)
        while true {
            let found = ns.range(of: "\n", options: [], range: searchRange)
            if found.location == NSNotFound { break }
            line += 1
            lineStart = found.location + 1
            searchRange = NSRange(location: lineStart, length: offset - lineStart)
        }
        return (line, offset - lineStart + 1)
    }

    public static func lineCount(_ text: String) -> Int {
        text.utf8.reduce(1) { $1 == 10 ? $0 + 1 : $0 }
    }
}
