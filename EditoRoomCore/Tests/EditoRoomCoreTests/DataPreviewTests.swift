import XCTest
@testable import EditoRoomCore

final class DataPreviewTests: XCTestCase {
    func testPreviewKindFromFileName() {
        XCTAssertEqual(DataPreview(fileName: "a.CSV"), .table)
        XCTAssertEqual(DataPreview(fileName: "a.tsv"), .table)
        XCTAssertEqual(DataPreview(fileName: "a.json"), .tree)
        XCTAssertEqual(DataPreview(fileName: "a.rtf"), .richText)
        XCTAssertNil(DataPreview(fileName: "a.log"))
        XCTAssertNil(DataPreview(fileName: "a.xml"))
    }

    // MARK: csv

    func testCSVQuotes() {
        let table = CSVTable(text: "이름,메모\r\n\"김, 민\",\"첫 줄\n둘째 \"\"줄\"\"\"\r\n끝,\r\n")
        XCTAssertEqual(table.rows, [["이름", "메모"], ["김, 민", "첫 줄\n둘째 \"줄\""], ["끝", ""]])
        XCTAssertEqual(table.columnCount, 2)
        XCTAssertFalse(table.isTruncated)
    }

    func testCSVDelimiters() {
        XCTAssertEqual(CSVTable(text: "a\tb\n1,5\t2").rows, [["a", "b"], ["1,5", "2"]])
        XCTAssertEqual(CSVTable(text: "\"a,b\";c\n1;2").rows, [["a,b", "c"], ["1", "2"]])
    }

    func testCSVEdges() {
        XCTAssertEqual(CSVTable(text: "").rows, [])
        XCTAssertEqual(CSVTable(text: "a,b\n\n\nc").rows, [["a", "b"], ["c"]])
        XCTAssertEqual(CSVTable(text: "\"\"\nx").rows, [[""], ["x"]])
        XCTAssertEqual(CSVTable(text: "a,\"닫히지 않음\nb").rows, [["a", "닫히지 않음\nb"]])
        XCTAssertEqual(CSVTable(text: "5\",b").rows, [["5\"", "b"]])
    }

    func testCSVLimits() {
        let text = (1...10).map { "\($0),x,y" }.joined(separator: "\n") + "\n"
        let table = CSVTable(text: text, maxRows: 3, maxColumns: 2)
        XCTAssertEqual(table.rows.count, 3)
        XCTAssertEqual(table.columnCount, 2)
        XCTAssertTrue(table.isTruncated)
        XCTAssertFalse(CSVTable(text: "a\nb\n", maxRows: 2).isTruncated)
    }

    func testCSVColumnWidths() {
        XCTAssertEqual(CSVTable(text: "a,한글이름,\(String(repeating: "x", count: 90))").columnWidths(), [4, 8, 32])
    }

    // MARK: json

    func testJSONKeepsOrderAndNumbers() throws {
        let tree = try JSONTree(text: #"{"b": 1.0, "a": [true, null, "줄\n\uD83D\uDE00"], "c": {}, "d": -2e+3}"#)
        XCTAssertEqual(tree.nodes.map(\.label), [nil, "b", "a", "0", "1", "2", "c", "d"])
        XCTAssertEqual(tree.nodes.map(\.depth), [0, 1, 1, 2, 2, 2, 1, 1])
        XCTAssertEqual(tree.nodes.map(\.value), [.object(count: 4), .number("1.0"), .array(count: 3), .bool(true), .null,
                                                 .string("줄\n😀"), .object(count: 0), .number("-2e+3")])
        XCTAssertFalse(tree.nodes[6].isExpandable)
    }

    func testJSONCollapse() throws {
        let tree = try JSONTree(text: #"{"a": [1, [2]], "b": 3}"#)
        XCTAssertEqual(tree.visibleIndices(collapsed: []), [0, 1, 2, 3, 4, 5])
        XCTAssertEqual(tree.visibleIndices(collapsed: [1]), [0, 1, 5])
        XCTAssertEqual(tree.visibleIndices(collapsed: [0]), [0])
        XCTAssertEqual(tree.expandable(fromDepth: 1), [1, 3])
    }

    func testJSONErrorsReportLine() {
        for (text, line) in [("{\n\"a\": 1,\n}", 3), ("[1, 2", 1), ("[01]", 1), ("{\"a\" 1}", 1), ("", 1), ("[1] x", 1), ("[\"\\q\"]", 1), ("[1.]", 1)] {
            XCTAssertThrowsError(try JSONTree(text: text), text) { XCTAssertEqual($0 as? JSONTree.ParseError, .init(line: line), text) }
        }
    }

    /// 앱처럼 스택이 작은 백그라운드 스레드에서 읽어도 괜찮아야 해요.
    func testJSONDepthLimit() async {
        let counts = await Task.detached { () -> [Int?] in
            [128, 100_000].map { depth in
                let text = String(repeating: "[", count: depth) + String(repeating: "]", count: depth)
                return try? JSONTree(text: text).nodes.count
            }
        }.value
        XCTAssertEqual(counts, [128, nil])
        XCTAssertThrowsError(try JSONTree(text: String(repeating: "[", count: 200))) {
            XCTAssertEqual($0 as? JSONTree.ParseError, .init(line: 1, isTooLarge: true))
        }
    }

    func testLargeFiles() throws {
        let json = "[" + (0..<20_000).map { #"{"id": \#($0), "name": "항목"}"# }.joined(separator: ",") + "]"
        XCTAssertEqual(try JSONTree(text: json).nodes.count, 60_001)
        let csv = String(repeating: "a,\"b, c\",가나다\n", count: 60_000)
        let table = CSVTable(text: csv)
        XCTAssertEqual(table.rows.count, 5000)
        XCTAssertTrue(table.isTruncated)
    }
}
