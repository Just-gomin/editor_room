import XCTest
@testable import EditoRoomCore

final class TextDocumentTests: XCTestCase {
    func testDirtyAndSaved() {
        var doc = TextDocument(decoded: DecodedText(text: "a\nb\nc", encoding: .utf8, lineEnding: .lf))
        XCTAssertFalse(doc.isDirty)
        doc.text = "a\nB\nc\nd"
        XCTAssertTrue(doc.isDirty)
        XCTAssertEqual(doc.changedLineCount, 2)
        doc.markSaved()
        XCTAssertFalse(doc.isDirty)
        XCTAssertEqual(doc.changedLineCount, 0)
    }

    func testEncodedKeepsLineEnding() throws {
        var doc = TextDocument(decoded: DecodedText(text: "x\ny", encoding: .utf8, lineEnding: .crlf))
        doc.text = "x\ny\nz"
        XCTAssertEqual(try doc.encoded(), Data("x\r\ny\r\nz".utf8))
    }

    func testPosition() {
        let text = "ab\n가나다\nx"
        XCTAssertEqual(TextDocument.position(in: text, utf16Offset: 0).line, 1)
        let pos = TextDocument.position(in: text, utf16Offset: 5)
        XCTAssertEqual(pos.line, 2)
        XCTAssertEqual(pos.column, 3)
        XCTAssertEqual(TextDocument.lineCount(text), 3)
    }
}
