import Foundation
import Markdown

public struct MarkdownHeading: Equatable, Identifiable, Sendable {
    /// HTML 안의 id(`h-0`, `h-1` …)
    public let anchor: String
    public let level: Int
    public let title: String
    public var id: String { anchor }
}

public struct RenderedMarkdown: Equatable, Sendable {
    /// `<body>` 안에 넣을 HTML 조각
    public let html: String
    public let headings: [MarkdownHeading]
}

/// GFM 마크다운을 HTML로 바꿔요. 표·체크박스·코드 블록(문법 강조)·제목 id를 넣어요.
public enum MarkdownRenderer {
    public static func render(_ markdown: String) -> RenderedMarkdown {
        let document = Document(parsing: markdown)
        var collector = HeadingCollector()
        collector.visit(document)
        var html = HTMLFormatter.format(document)
        html = addHeadingAnchors(html)
        html = highlightCodeBlocks(html)
        let headings = collector.headings.enumerated().map { index, heading in
            MarkdownHeading(anchor: "h-\(index)", level: heading.level, title: heading.title)
        }
        return RenderedMarkdown(html: html, headings: headings)
    }

    struct HeadingCollector: MarkupWalker {
        var headings: [(level: Int, title: String)] = []
        mutating func visitHeading(_ heading: Heading) {
            headings.append((heading.level, heading.plainText))
        }
    }

    static func addHeadingAnchors(_ html: String) -> String {
        let regex = try! NSRegularExpression(pattern: "<h([1-6])>")
        let ns = html as NSString
        var output = ""
        var cursor = 0
        var index = 0
        for match in regex.matches(in: html, range: NSRange(location: 0, length: ns.length)) {
            output += ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            output += "<h\(ns.substring(with: match.range(at: 1))) id=\"h-\(index)\">"
            index += 1
            cursor = match.range.location + match.range.length
        }
        output += ns.substring(from: cursor)
        return output
    }

    /// `<pre><code class="language-swift">…</code></pre>`의 내용을 강조 span으로 바꿔요.
    static func highlightCodeBlocks(_ html: String) -> String {
        let regex = try! NSRegularExpression(pattern: "<code class=\"language-([^\"]+)\">([\\s\\S]*?)</code>")
        let ns = html as NSString
        var output = ""
        var cursor = 0
        for match in regex.matches(in: html, range: NSRange(location: 0, length: ns.length)) {
            let name = ns.substring(with: match.range(at: 1))
            let body = ns.substring(with: match.range(at: 2))
            output += ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            if let language = CodeLanguage(fenceName: name) {
                let highlighted = CodeHighlighter.html(unescape(body), language: language)
                output += "<code class=\"language-\(name)\">\(highlighted)</code>"
            } else {
                output += ns.substring(with: match.range)
            }
            cursor = match.range.location + match.range.length
        }
        output += ns.substring(from: cursor)
        return output
    }

    static func unescape(_ text: String) -> String {
        text.replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
    }
}
