import Markdown
import SwiftUI
import UIKit

enum MarkdownHTML {
    /// GFM(표·체크박스·코드 블록)을 HTML 조각으로 바꿔요.
    static func body(from markdown: String) -> String {
        HTMLFormatter.format(Document(parsing: markdown))
    }

    /// 본문 조각을 토큰 색·글꼴로 꾸민 완전한 HTML 문서로 감싸요.
    static func page(body: String, dark: Bool) -> String {
        """
        <!doctype html><html><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>\(css(dark: dark))</style></head><body>\(body)</body></html>
        """
    }

    static func css(dark: Bool) -> String {
        let c = { (color: Color) in cssHex(color, dark: dark) }
        return """
        :root { color-scheme: \(dark ? "dark" : "light"); }
        body { margin: 0; padding: \(Int(RoomSpace.space4))px; background: \(c(RoomColor.bgSurface)); color: \(c(RoomColor.ink));
               font: \(Int(RoomTextStyle.docBody.size))px/\(Int(RoomTextStyle.docBody.lineHeight))px -apple-system, "Pretendard", sans-serif; }
        h1 { font-size: \(Int(RoomTextStyle.docH1.size))px; line-height: \(Int(RoomTextStyle.docH1.lineHeight))px; }
        h2 { font-size: \(Int(RoomTextStyle.docH2.size))px; line-height: \(Int(RoomTextStyle.docH2.lineHeight))px; }
        a { color: \(c(RoomColor.wood)); text-decoration: underline; }
        code, pre { font-family: ui-monospace, monospace; font-size: \(Int(RoomTextStyle.code.size))px; }
        pre { background: \(c(RoomColor.bgSunken)); padding: \(Int(RoomSpace.space3))px; border-radius: \(Int(RoomRadius.sm))px; overflow-x: auto; }
        table { border-collapse: collapse; }
        th, td { border: \(Int(RoomStroke.hair))px solid \(c(RoomColor.border)); padding: \(Int(RoomSpace.space1))px \(Int(RoomSpace.space2))px; }
        blockquote { margin: 0; padding-left: \(Int(RoomSpace.space3))px; border-left: \(Int(RoomStroke.thick))px solid \(c(RoomColor.border)); color: \(c(RoomColor.inkMuted)); }
        """
    }

    /// 토큰 색을 라이트·다크 중 하나로 풀어 CSS 값으로 바꿔요.
    static func cssHex(_ color: Color, dark: Bool) -> String {
        let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
        let resolved = UIColor(color).resolvedColor(with: traits)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        resolved.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
    }

    static let sampleMarkdown = """
    # 편집실 미리보기

    **굵게**, *기울임*, `코드`, [링크](https://example.com)

    | 형식 | 확장자 | 보기 |
    | --- | --- | --- |
    | 마크다운 | .md | 렌더링 |
    | HTML | .html | 웹뷰 |

    - [x] 표 렌더링
    - [ ] 체크박스 렌더링

    ```swift
    let name = "editoroom"
    print("안녕, \\(name)")
    ```

    > 인용문도 확인해요.
    """

    static let sampleHTML = """
    <!doctype html><html><head><meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1"></head>
    <body style="font-family: -apple-system; padding: 16px">
    <h1>HTML 미리보기</h1>
    <p id="script-probe">스크립트 꺼짐</p>
    <script>document.getElementById('script-probe').textContent = '스크립트 실행됨';</script>
    <p>소스를 고치면 바로 반영돼요.</p>
    </body></html>
    """
}
