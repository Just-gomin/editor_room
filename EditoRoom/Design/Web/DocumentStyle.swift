import SwiftUI
import UIKit

/// 마크다운 미리보기에 쓰는 CSS. 디자인 토큰의 라이트·다크 값을 그대로 옮겨요.
enum DocumentStyle {
    static func page(body: String, fontSize: Int) -> String {
        """
        <!DOCTYPE html>
        <html><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>\(css(fontSize: fontSize))</style>
        </head><body><article>\(body)</article></body></html>
        """
    }

    private static func hex(_ color: Color, _ style: UIUserInterfaceStyle) -> String {
        let resolved = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        resolved.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
    }

    private static let colorNames: [(String, Color)] = [
        ("bg", RoomColor.bgApp), ("sunken", RoomColor.bgSunken), ("subtle", RoomColor.bgSubtle),
        ("border", RoomColor.border), ("ink", RoomColor.ink), ("muted", RoomColor.inkMuted), ("faint", RoomColor.inkFaint),
        ("wood", RoomColor.wood), ("woodsoft", RoomColor.woodSoft), ("primarysoft", RoomColor.primarySoft),
        ("keyword", RoomColor.synKeyword), ("type", RoomColor.synType), ("string", RoomColor.synString),
        ("tag", RoomColor.synTag), ("attr", RoomColor.synAttr), ("comment", RoomColor.synComment),
    ]

    private static func variables(_ style: UIUserInterfaceStyle) -> String {
        colorNames.map { "--\($0.0): \(hex($0.1, style));" }.joined(separator: " ")
    }

    private static func fontFace(_ family: String, _ file: String, weight: Int) -> String {
        "@font-face { font-family: '\(family)'; src: url('editoroom://font/\(file)'); font-weight: \(weight); }"
    }

    static func css(fontSize: Int) -> String {
        let body = RoomTextStyle.docBody
        let h1 = RoomTextStyle.docH1
        let h2 = RoomTextStyle.docH2
        let code = RoomTextStyle.code
        let space = RoomSpace.self
        return """
        \(fontFace("Pretendard", "Pretendard-Regular.otf", weight: 400))
        \(fontFace("Pretendard", "Pretendard-Medium.otf", weight: 500))
        \(fontFace("Pretendard", "Pretendard-SemiBold.otf", weight: 600))
        \(fontFace("Pretendard", "Pretendard-Bold.otf", weight: 700))
        \(fontFace("JetBrains Mono", "JetBrainsMono-Regular.ttf", weight: 400))
        \(fontFace("JetBrains Mono", "JetBrainsMono-Bold.ttf", weight: 700))
        :root { \(variables(.light)) --size: \(fontSize)px; color-scheme: light dark; }
        @media (prefers-color-scheme: dark) { :root { \(variables(.dark)) } }
        html { -webkit-text-size-adjust: 100%; }
        body { margin: 0; background: var(--bg); color: var(--ink);
          font-family: 'Pretendard', -apple-system, sans-serif; font-size: var(--size);
          line-height: \(body.lineHeight / body.size); word-break: keep-all; overflow-wrap: anywhere; }
        article { padding: \(space.space4 + 4)px \(space.space4 + 4)px \(space.space6 * 4)px; max-width: 760px; margin: 0 auto; }
        h1, h2, h3, h4 { color: var(--ink); scroll-margin-top: \(space.space4)px; }
        h1 { font-size: calc(var(--size) * \(h1.size / body.size)); line-height: \(h1.lineHeight / h1.size); font-weight: 700; margin: \(space.space6)px 0 \(space.space3)px; }
        h2 { font-size: calc(var(--size) * \(h2.size / body.size)); line-height: \(h2.lineHeight / h2.size); font-weight: 600; margin: \(space.space6)px 0 \(space.space2)px; }
        h3, h4 { font-size: calc(var(--size) * 1.125); font-weight: 600; margin: \(space.space4)px 0 \(space.space2)px; }
        h1:first-child, h2:first-child { margin-top: 0; }
        p, ul, ol, blockquote, pre, table { margin: 0 0 \(space.space3)px; }
        a { color: var(--wood); text-decoration: underline; }
        ul, ol { padding-left: \(space.space6)px; }
        li { margin: \(space.space1)px 0; }
        li > p { margin: 0; }
        li:has(> input[type=checkbox]) > p { display: inline; }
        li:has(> input[type=checkbox]) { list-style: none; margin-left: -\(space.space6)px; }
        input[type=checkbox] { accent-color: var(--wood); width: 1em; height: 1em; margin: 0 \(space.space2)px 0 0; vertical-align: -0.1em; }
        blockquote { border-left: \(RoomStroke.thick)px solid var(--wood); padding: \(space.space1)px \(space.space3)px; color: var(--muted); background: var(--woodsoft); border-radius: 0 \(RoomRadius.sm)px \(RoomRadius.sm)px 0; }
        code { font-family: 'JetBrains Mono', ui-monospace, monospace; font-size: 0.875em; background: var(--sunken); padding: 1px \(space.space1)px; border-radius: \(RoomRadius.sm)px; }
        pre { background: var(--sunken); padding: \(space.space3)px; border-radius: \(RoomRadius.md)px; overflow-x: auto; line-height: \(code.lineHeight / code.size); }
        pre code { background: none; padding: 0; font-size: \(code.size / body.size)em; }
        table { border-collapse: collapse; display: block; overflow-x: auto; }
        th, td { border: \(RoomStroke.hair)px solid var(--border); padding: \(space.space1 + 2)px \(space.space3)px; text-align: left; }
        th { background: var(--sunken); font-weight: 600; }
        hr { border: none; border-top: \(RoomStroke.hair)px solid var(--border); margin: \(space.space6)px 0; }
        img { max-width: 100%; border-radius: \(RoomRadius.md)px; }
        .tok-keyword { color: var(--keyword); } .tok-type { color: var(--type); } .tok-string { color: var(--string); }
        .tok-comment { color: var(--comment); font-style: italic; } .tok-number { color: var(--attr); }
        .tok-attribute { color: var(--attr); } .tok-tag { color: var(--tag); }
        """
    }
}
