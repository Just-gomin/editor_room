import XCTest
@testable import EditoRoom

final class MarkdownHTMLTests: XCTestCase {
    func testTableBecomesHTMLTable() {
        let html = MarkdownHTML.body(from: "| a | b |\n| --- | --- |\n| 1 | 2 |")
        XCTAssertTrue(html.contains("<table>"), html)
        XCTAssertTrue(html.contains("<td>1</td>") || html.contains(">1</td>"), html)
    }

    func testTaskListBecomesCheckboxes() {
        let html = MarkdownHTML.body(from: "- [x] 끝남\n- [ ] 남음")
        XCTAssertTrue(html.contains("type=\"checkbox\""), html)
        XCTAssertTrue(html.contains("checked"), html)
    }

    func testFencedCodeBlock() {
        let html = MarkdownHTML.body(from: "```swift\nlet a = 1\n```")
        XCTAssertTrue(html.contains("<pre><code"), html)
        XCTAssertTrue(html.contains("let a = 1"), html)
    }

    func testPageUsesTokenColors() {
        let light = MarkdownHTML.css(dark: false)
        let dark = MarkdownHTML.css(dark: true)
        XCTAssertTrue(light.contains("#FFFFFF"), "bg-surface 라이트")
        XCTAssertTrue(dark.contains("#1F1C18"), "bg-surface 다크")
        XCTAssertTrue(light.contains("#8A6A4A"), "wood 라이트(링크)")
    }
}
