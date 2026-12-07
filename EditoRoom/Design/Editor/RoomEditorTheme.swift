import Runestone
import SwiftUI
import UIKit

/// Runestone 테마. 색은 모두 디자인 토큰에서 가져와요.
final class RoomEditorTheme: Runestone.Theme {
    let font: UIFont
    let lineNumberFont: UIFont

    init(style: RoomTextStyle) {
        let base = UIFont(name: style.fontName, size: style.size) ?? .monospacedSystemFont(ofSize: style.size, weight: .regular)
        font = UIFontMetrics(forTextStyle: .body).scaledFont(for: base)
        let numberBase = UIFont(name: RoomTextStyle.code.fontName, size: RoomTextStyle.code.size) ?? base
        lineNumberFont = UIFontMetrics(forTextStyle: .caption1).scaledFont(for: numberBase)
    }

    private static func ui(_ color: Color) -> UIColor { UIColor(color) }

    let textColor = ui(RoomColor.ink)
    let gutterBackgroundColor = ui(RoomColor.bgApp)
    let gutterHairlineColor = ui(RoomColor.bgApp)
    let gutterHairlineWidth: CGFloat = 0
    let lineNumberColor = ui(RoomColor.inkFaint)
    let selectedLineBackgroundColor = ui(RoomColor.primarySoft)
    let selectedLinesLineNumberColor = ui(RoomColor.primaryStrong)
    let selectedLinesGutterBackgroundColor = ui(RoomColor.primarySoft)
    let invisibleCharactersColor = ui(RoomColor.inkFaint)
    let pageGuideHairlineColor = ui(RoomColor.border)
    let pageGuideHairlineWidth = RoomStroke.hair
    let pageGuideBackgroundColor = ui(RoomColor.bgSunken)
    let markedTextBackgroundColor = ui(RoomColor.woodSoft)
    let markedTextBackgroundCornerRadius = RoomRadius.sm

    /// Tree-sitter 강조 이름(keyword, string.special…)을 토큰 색으로 바꿔요. 점 앞부분으로 거슬러 올라가며 찾아요.
    func textColor(for highlightName: String) -> UIColor? {
        var name = highlightName
        while true {
            if let color = Self.colors[name] { return Self.ui(color) }
            guard let dot = name.lastIndex(of: ".") else { return nil }
            name = String(name[..<dot])
        }
    }

    func fontTraits(for highlightName: String) -> FontTraits {
        if highlightName.hasPrefix("text.strong") || highlightName.hasPrefix("text.title") { return .bold }
        if highlightName.hasPrefix("text.emphasis") { return .italic }
        return []
    }

    private static let colors: [String: Color] = [
        "keyword": RoomColor.synKeyword,
        "conditional": RoomColor.synKeyword,
        "repeat": RoomColor.synKeyword,
        "include": RoomColor.synKeyword,
        "operator": RoomColor.inkMuted,
        "variable.builtin": RoomColor.synKeyword,
        "string": RoomColor.synString,
        "character": RoomColor.synString,
        "escape": RoomColor.synAttr,
        "comment": RoomColor.synComment,
        "type": RoomColor.synType,
        "constructor": RoomColor.synType,
        "function": RoomColor.synType,
        "method": RoomColor.synType,
        "number": RoomColor.synAttr,
        "float": RoomColor.synAttr,
        "boolean": RoomColor.synKeyword,
        "constant": RoomColor.synAttr,
        "constant.builtin": RoomColor.synKeyword,
        "tag": RoomColor.synTag,
        "attribute": RoomColor.synAttr,
        "property": RoomColor.synAttr,
        "label": RoomColor.synAttr,
        "punctuation.special": RoomColor.synComment,
        // 마크다운
        "text.title": RoomColor.synTag,
        "text.literal": RoomColor.synString,
        "text.uri": RoomColor.wood,
        "text.reference": RoomColor.wood,
    ]
}
