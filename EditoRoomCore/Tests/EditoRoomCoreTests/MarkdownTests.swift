import XCTest
@testable import EditoRoomCore

final class MarkdownTests: XCTestCase {
    func testRenderGFM() {
        let rendered = MarkdownRenderer.render("""
        # 할 일 앱

        | a | b |
        | --- | --- |
        | 1 | 2 |

        - [x] 끝남
        - [ ] 남음

        ## 시작하기

        ```swift
        let name = "editoroom" // 이름
        ```
        """)
        XCTAssertTrue(rendered.html.contains("<h1 id=\"h-0\">"), rendered.html)
        XCTAssertTrue(rendered.html.contains("<h2 id=\"h-1\">"), rendered.html)
        XCTAssertTrue(rendered.html.contains("<table>"))
        XCTAssertTrue(rendered.html.contains("type=\"checkbox\""))
        XCTAssertTrue(rendered.html.contains("<span class=\"tok-keyword\">let</span>"), rendered.html)
        XCTAssertTrue(rendered.html.contains("<span class=\"tok-string\">&quot;editoroom&quot;</span>"), rendered.html)
        XCTAssertTrue(rendered.html.contains("<span class=\"tok-comment\">// 이름</span>"), rendered.html)
        XCTAssertEqual(rendered.headings.map(\.title), ["할 일 앱", "시작하기"])
        XCTAssertEqual(rendered.headings.map(\.level), [1, 2])
    }

    func testHighlighterEscapes() {
        let html = CodeHighlighter.html("<div class=\"a\">&</div>", language: .xml)
        XCTAssertFalse(html.contains("<div"))
        XCTAssertTrue(html.contains("&amp;"))
    }

    private func apply(_ format: MarkdownFormat, _ text: String, _ location: Int, _ length: Int = 0) -> TextEdit {
        format.apply(to: text, selection: NSRange(location: location, length: length))
    }

    func testBoldWrapAndUnwrap() {
        let wrapped = apply(.bold, "로그인하면 동기화", 0, 5)
        XCTAssertEqual(wrapped.text, "**로그인하면** 동기화")
        XCTAssertEqual(wrapped.selection, NSRange(location: 2, length: 5))
        let unwrapped = MarkdownFormat.bold.apply(to: wrapped.text, selection: wrapped.selection)
        XCTAssertEqual(unwrapped.text, "로그인하면 동기화")
    }

    func testEmptySelectionInsertsMarkers() {
        let edit = apply(.italic, "ab", 1)
        XCTAssertEqual(edit.text, "a**b")
        XCTAssertEqual(edit.selection, NSRange(location: 2, length: 0))
    }

    func testHeadingCycles() {
        var edit = apply(.heading, "제목\n본문", 1)
        XCTAssertEqual(edit.text, "# 제목\n본문")
        edit = MarkdownFormat.heading.apply(to: edit.text, selection: edit.selection)
        XCTAssertEqual(edit.text, "## 제목\n본문")
        edit = MarkdownFormat.heading.apply(to: edit.text, selection: edit.selection)
        edit = MarkdownFormat.heading.apply(to: edit.text, selection: edit.selection)
        XCTAssertEqual(edit.text, "제목\n본문")
    }

    func testListAndCheckbox() {
        let list = apply(.bulletList, "하나\n둘", 0, 4)
        XCTAssertEqual(list.text, "- 하나\n- 둘")
        let back = MarkdownFormat.bulletList.apply(to: list.text, selection: list.selection)
        XCTAssertEqual(back.text, "하나\n둘")
        var box = apply(.checkbox, "할 일", 0)
        XCTAssertEqual(box.text, "- [ ] 할 일")
        box = MarkdownFormat.checkbox.apply(to: box.text, selection: box.selection)
        XCTAssertEqual(box.text, "- [x] 할 일")
    }

    func testCodeAndLink() {
        XCTAssertEqual(apply(.code, "npm install", 0, 11).text, "`npm install`")
        XCTAssertEqual(apply(.code, "a\nb", 0, 3).text, "```\na\nb\n```")
        let link = apply(.link, "편집실", 0, 3)
        XCTAssertEqual(link.text, "[편집실](https://)")
        XCTAssertEqual(link.selection, NSRange(location: 6, length: 8))
    }
}
