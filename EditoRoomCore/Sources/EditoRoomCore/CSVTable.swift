import Foundation

/// csv·tsv를 표로 읽어요. 보기 전용이고, 원본 글자는 바꾸지 않아요.
public struct CSVTable: Equatable, Sendable {
    public private(set) var rows: [[String]] = []
    public private(set) var columnCount = 0
    /// 줄이나 칸이 너무 많아서 앞부분만 읽었는지
    public private(set) var isTruncated = false

    /// 큰따옴표로 감싼 칸 안의 쉼표·줄바꿈·겹따옴표("")를 처리해요.
    public init(text: String, delimiter: UInt8? = nil, maxRows: Int = 5000, maxColumns: Int = 100) {
        let bytes = Array(text.utf8)
        let separator = delimiter ?? Self.detectDelimiter(bytes)
        let quote = UInt8(ascii: "\""), lf = UInt8(ascii: "\n"), cr = UInt8(ascii: "\r")
        var row: [String] = []
        var field: [UInt8] = []
        var inQuotes = false
        var startedQuoted = false
        var index = bytes.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : 0

        func endField() {
            if row.count < maxColumns {
                row.append(String(decoding: field, as: UTF8.self))
            } else {
                isTruncated = true
            }
            field.removeAll(keepingCapacity: true)
            startedQuoted = false
        }
        func endRow() {
            // 완전히 빈 줄은 건너뛰어요.
            let isBlank = row.isEmpty && field.isEmpty && !startedQuoted
            if !isBlank {
                endField()
                columnCount = max(columnCount, row.count)
                rows.append(row)
            }
            row.removeAll(keepingCapacity: true)
        }

        while index < bytes.count {
            if rows.count == maxRows {
                if bytes[index...].contains(where: { $0 != lf && $0 != cr }) { isTruncated = true }
                return
            }
            let byte = bytes[index]
            if inQuotes {
                if byte != quote {
                    field.append(byte)
                } else if index + 1 < bytes.count, bytes[index + 1] == quote {
                    field.append(quote)
                    index += 1
                } else {
                    inQuotes = false
                }
            } else if byte == quote, field.isEmpty, !startedQuoted {
                inQuotes = true
                startedQuoted = true
            } else if byte == separator {
                endField()
            } else if byte == lf || byte == cr {
                endRow()
                if byte == cr, index + 1 < bytes.count, bytes[index + 1] == lf { index += 1 }
            } else {
                field.append(byte)
            }
            index += 1
        }
        endRow()
    }

    /// 첫 줄에 가장 많이 나온 구분자(쉼표, 탭, 세미콜론)를 골라요. 따옴표 안은 세지 않아요.
    static func detectDelimiter(_ bytes: [UInt8]) -> UInt8 {
        let candidates = [UInt8(ascii: ","), UInt8(ascii: "\t"), UInt8(ascii: ";")]
        var counts = [0, 0, 0]
        var inQuotes = false
        for byte in bytes {
            if byte == UInt8(ascii: "\"") { inQuotes.toggle() }
            if inQuotes { continue }
            if byte == UInt8(ascii: "\n") || byte == UInt8(ascii: "\r") { break }
            if let index = candidates.firstIndex(of: byte) { counts[index] += 1 }
        }
        let best = counts.max() ?? 0
        return best == 0 ? candidates[0] : candidates[counts.firstIndex(of: best)!]
    }

    /// 칸 너비를 정할 글자 수. 앞쪽 200줄만 보고, 한글처럼 넓은 글자는 두 칸으로 세요.
    public func columnWidths(minimum: Int = 4, maximum: Int = 32) -> [Int] {
        var widths = Array(repeating: minimum, count: columnCount)
        for row in rows.prefix(200) {
            for (index, cell) in row.enumerated() {
                var width = 0
                for scalar in cell.unicodeScalars {
                    width += scalar.value >= 0x1100 ? 2 : 1
                    if width >= maximum { break }
                }
                widths[index] = min(max(widths[index], width), maximum)
            }
        }
        return widths
    }
}
