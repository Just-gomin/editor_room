import XCTest
@testable import EditoRoomCore

final class IndentStyleTests: XCTestCase {
    func testTwoSpaces() {
        let html = "<html>\n  <head>\n    <title>a</title>\n  </head>\n</html>"
        XCTAssertEqual(IndentStyle.detect(html), .spaces(2))
    }

    func testFourSpaces() {
        let py = "def a():\n    if x:\n        return 1\n    return 2\n"
        XCTAssertEqual(IndentStyle.detect(py), .spaces(4))
    }

    func testTabs() {
        let go = "func a() {\n\tif x {\n\t\treturn\n\t}\n}\n"
        XCTAssertEqual(IndentStyle.detect(go), .tab)
    }

    func testNoIndentDefaultsToFourSpaces() {
        XCTAssertEqual(IndentStyle.detect("# 제목\n\n본문"), .spaces(4))
    }
}
