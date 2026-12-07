import Foundation

/// 편집 결과: 바뀐 글과 새 선택 범위(UTF-16 기준)
public struct TextEdit: Equatable, Sendable {
    public var text: String
    public var selection: NSRange

    public init(text: String, selection: NSRange) {
        self.text = text
        self.selection = selection
    }
}

/// 마크다운 서식 툴바의 동작
public enum MarkdownFormat: String, CaseIterable, Sendable {
    case heading, bold, italic, bulletList, checkbox, code, link

    public func apply(to text: String, selection: NSRange) -> TextEdit {
        let ns = text as NSString
        let selection = NSRange(location: min(selection.location, ns.length),
                                length: min(selection.length, ns.length - min(selection.location, ns.length)))
        switch self {
        case .bold: return Self.wrap(text, selection, marker: "**")
        case .italic: return Self.wrap(text, selection, marker: "*")
        case .code:
            let selected = ns.substring(with: selection)
            if selected.contains("\n") { return Self.fence(text, selection) }
            return Self.wrap(text, selection, marker: "`")
        case .link: return Self.link(text, selection)
        case .heading: return Self.transformLines(text, selection, Self.cycleHeading)
        case .bulletList:
            let lines = Self.selectedLines(text, selection)
            let allBulleted = lines.allSatisfy { $0.hasPrefix("- ") && !$0.hasPrefix("- [") }
            return Self.transformLines(text, selection) { line in
                allBulleted ? String(line.dropFirst(2)) : (line.hasPrefix("- ") ? line : "- " + line)
            }
        case .checkbox:
            return Self.transformLines(text, selection) { line in
                if line.hasPrefix("- [ ] ") { return "- [x] " + line.dropFirst(6) }
                if line.hasPrefix("- [x] ") || line.hasPrefix("- [X] ") { return "- [ ] " + line.dropFirst(6) }
                if line.hasPrefix("- ") { return "- [ ] " + line.dropFirst(2) }
                return "- [ ] " + line
            }
        }
    }

    // MARK: - 감싸기

    static func wrap(_ text: String, _ selection: NSRange, marker: String) -> TextEdit {
        let ns = text as NSString
        let m = (marker as NSString).length
        // 선택 바깥이 이미 감싸져 있으면 풀어요.
        if selection.location >= m, selection.location + selection.length + m <= ns.length,
           ns.substring(with: NSRange(location: selection.location - m, length: m)) == marker,
           ns.substring(with: NSRange(location: selection.location + selection.length, length: m)) == marker,
           !(marker == "*" && Self.isBoldBoundary(ns, selection)) {
            let outer = NSRange(location: selection.location - m, length: selection.length + 2 * m)
            let inner = ns.substring(with: selection)
            return TextEdit(text: ns.replacingCharacters(in: outer, with: inner),
                            selection: NSRange(location: selection.location - m, length: selection.length))
        }
        // 선택 안쪽이 감싸져 있으면 풀어요.
        let selected = ns.substring(with: selection)
        if selected.count >= 2 * marker.count, selected.hasPrefix(marker), selected.hasSuffix(marker),
           !(marker == "*" && selected.hasPrefix("**")) {
            let inner = String(selected.dropFirst(marker.count).dropLast(marker.count))
            return TextEdit(text: ns.replacingCharacters(in: selection, with: inner),
                            selection: NSRange(location: selection.location, length: (inner as NSString).length))
        }
        let wrapped = marker + selected + marker
        return TextEdit(text: ns.replacingCharacters(in: selection, with: wrapped),
                        selection: NSRange(location: selection.location + m, length: selection.length))
    }

    /// '*'로 풀려는데 실제로는 '**'의 일부인 경우
    private static func isBoldBoundary(_ ns: NSString, _ selection: NSRange) -> Bool {
        guard selection.location >= 2, selection.location + selection.length + 2 <= ns.length else { return false }
        return ns.substring(with: NSRange(location: selection.location - 2, length: 2)) == "**"
            && ns.substring(with: NSRange(location: selection.location + selection.length, length: 2)) == "**"
    }

    static func fence(_ text: String, _ selection: NSRange) -> TextEdit {
        let ns = text as NSString
        let selected = ns.substring(with: selection)
        let block = "```\n" + selected + (selected.hasSuffix("\n") ? "" : "\n") + "```"
        return TextEdit(text: ns.replacingCharacters(in: selection, with: block),
                        selection: NSRange(location: selection.location + 4, length: (selected as NSString).length))
    }

    static func link(_ text: String, _ selection: NSRange) -> TextEdit {
        let ns = text as NSString
        let selected = ns.substring(with: selection)
        let placeholder = "https://"
        if selected.isEmpty {
            let inserted = "[](\(placeholder))"
            return TextEdit(text: ns.replacingCharacters(in: selection, with: inserted),
                            selection: NSRange(location: selection.location + 1, length: 0))
        }
        let inserted = "[\(selected)](\(placeholder))"
        let urlStart = selection.location + (selected as NSString).length + 3
        return TextEdit(text: ns.replacingCharacters(in: selection, with: inserted),
                        selection: NSRange(location: urlStart, length: (placeholder as NSString).length))
    }

    // MARK: - 줄 단위

    static func lineRange(_ text: String, _ selection: NSRange) -> NSRange {
        (text as NSString).lineRange(for: selection)
    }

    static func selectedLines(_ text: String, _ selection: NSRange) -> [String] {
        let ns = text as NSString
        var block = ns.substring(with: lineRange(text, selection))
        if block.hasSuffix("\n") { block.removeLast() }
        return block.components(separatedBy: "\n")
    }

    static func transformLines(_ text: String, _ selection: NSRange, _ transform: (String) -> String) -> TextEdit {
        let ns = text as NSString
        let range = lineRange(text, selection)
        var block = ns.substring(with: range)
        let trailingNewline = block.hasSuffix("\n")
        if trailingNewline { block.removeLast() }
        let lines = block.components(separatedBy: "\n")
        let changed = lines.map(transform).joined(separator: "\n") + (trailingNewline ? "\n" : "")
        let newText = ns.replacingCharacters(in: range, with: changed)
        let delta = (changed as NSString).length - range.length
        if lines.count == 1 {
            // 한 줄이면 커서를 줄 끝 기준으로 같은 자리에 둬요.
            let caret = max(range.location, selection.location + selection.length + delta)
            return TextEdit(text: newText, selection: NSRange(location: caret, length: 0))
        }
        let length = (changed as NSString).length - (trailingNewline ? 1 : 0)
        return TextEdit(text: newText, selection: NSRange(location: range.location, length: length))
    }

    static func cycleHeading(_ line: String) -> String {
        var level = 0
        for character in line {
            if character == "#" { level += 1 } else { break }
        }
        let hasSpace = level > 0 && line.dropFirst(level).hasPrefix(" ")
        let body = hasSpace ? String(line.dropFirst(level + 1)) : line
        if level == 0 || !hasSpace { return "# " + line }
        if level >= 3 { return body }
        return String(repeating: "#", count: level + 1) + " " + body
    }
}
