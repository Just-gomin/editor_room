import EditoRoomCore
import Runestone
import SwiftUI
import UIKit

/// 편집기에 명령을 보내요(서식 적용, 찾기, 실행 취소). 화면이 하나씩 만들어 SourceEditor에 넘겨요.
@MainActor
final class EditorController: FindBarPresenting {
    fileprivate weak var textView: TextView?

    var isFindBarVisible: Bool { textView?.findInteraction?.isFindNavigatorVisible ?? false }

    var selectedRange: NSRange { textView?.selectedRange ?? NSRange(location: 0, length: 0) }

    /// 선택 영역을 바꾸는 편집을 실행 취소할 수 있게 적용해요.
    func apply(_ edit: TextEdit, replacing original: String) {
        guard let textView else { return }
        let old = original as NSString
        let new = edit.text as NSString
        // 앞뒤 공통 부분을 빼고 바뀐 곳만 바꿔요.
        var prefix = 0
        let limit = min(old.length, new.length)
        while prefix < limit, old.character(at: prefix) == new.character(at: prefix) { prefix += 1 }
        var suffix = 0
        while suffix < limit - prefix,
              old.character(at: old.length - 1 - suffix) == new.character(at: new.length - 1 - suffix) { suffix += 1 }
        let range = NSRange(location: prefix, length: old.length - prefix - suffix)
        let replacement = new.substring(with: NSRange(location: prefix, length: new.length - prefix - suffix))
        textView.replace(range, withText: replacement)
        textView.selectedRange = edit.selection
        textView.editorDelegate?.textViewDidChange(textView)
    }

    func find() {
        guard let textView else { return }
        textView.becomeFirstResponder()
        textView.findInteraction?.presentFindNavigator(showingReplace: textView.isEditable)
    }

    func undo() {
        textView?.undoManager?.undo()
    }

    var canUndo: Bool { textView?.undoManager?.canUndo ?? false }

    func focus() {
        textView?.becomeFirstResponder()
    }

    func endEditing() {
        textView?.resignFirstResponder()
    }
}

/// Runestone 편집기. 줄 번호, 문법 강조, 찾기를 지원해요.
struct SourceEditor: UIViewRepresentable {
    @Binding var text: String
    let syntax: EditorSyntax
    var isEditable = true
    var wrapsLines = true
    var showsLineNumbers = true
    var style: RoomTextStyle = .code
    var controller: EditorController?
    var onSelectionChange: (_ line: Int, _ column: Int) -> Void = { _, _ in }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> TextView {
        let view = TextView()
        view.editorDelegate = context.coordinator
        view.backgroundColor = UIColor(RoomColor.bgApp)
        view.isFindInteractionEnabled = true
        view.autocorrectionType = .no
        view.autocapitalizationType = .none
        view.smartQuotesType = .no
        view.smartDashesType = .no
        view.spellCheckingType = .no
        view.lineSelectionDisplayType = .line
        view.gutterLeadingPadding = RoomSpace.space3
        view.gutterTrailingPadding = RoomSpace.space3
        view.textContainerInset = UIEdgeInsets(top: RoomSpace.space3, left: 0, bottom: RoomSpace.space6 * 4, right: RoomSpace.space4)
        view.characterPairs = []
        view.alwaysBounceVertical = true
        view.keyboardDismissMode = .interactive
        let theme = makeTheme(view)
        // Runestone은 글꼴 줄 높이에 곱하는 방식이라, 토큰의 줄 높이가 되도록 비율을 구해요.
        view.lineHeightMultiplier = max(1, style.lineHeight / theme.font.lineHeight)
        context.coordinator.load(into: view, text: text, theme: theme, syntax: syntax)
        configure(view)
        controller?.textView = view
        return view
    }

    func updateUIView(_ view: TextView, context: Context) {
        context.coordinator.parent = self
        controller?.textView = view
        configure(view)
        let scheme = context.environment.colorScheme
        if context.coordinator.colorScheme != scheme {
            context.coordinator.colorScheme = scheme
            view.theme = makeTheme(view)
            view.backgroundColor = UIColor(RoomColor.bgApp)
        }
        if context.coordinator.syntax != syntax || context.coordinator.lastText != text {
            // 밖에서 내용이 바뀌었을 때(백업 되돌리기 등)만 다시 넣어요.
            let selection = view.selectedRange
            context.coordinator.load(into: view, text: text, theme: makeTheme(view), syntax: syntax)
            let length = (text as NSString).length
            view.selectedRange = NSRange(location: min(selection.location, length), length: 0)
        }
    }

    private func configure(_ view: TextView) {
        if view.isEditable != isEditable { view.isEditable = isEditable }
        if view.isLineWrappingEnabled != wrapsLines { view.isLineWrappingEnabled = wrapsLines }
        if view.showLineNumbers != showsLineNumbers { view.showLineNumbers = showsLineNumbers }
    }

    private func makeTheme(_ view: TextView) -> RoomEditorTheme {
        RoomEditorTheme(style: style)
    }

    @MainActor
    final class Coordinator: NSObject, @preconcurrency TextViewDelegate {
        var parent: SourceEditor
        var lastText: String = ""
        var syntax: EditorSyntax?
        var colorScheme: ColorScheme?

        init(_ parent: SourceEditor) {
            self.parent = parent
        }

        func load(into view: TextView, text: String, theme: RoomEditorTheme, syntax: EditorSyntax) {
            lastText = text
            self.syntax = syntax
            switch IndentStyle.detect(text) {
            case .tab: view.indentStrategy = .tab(length: 4)
            case let .spaces(width): view.indentStrategy = .space(length: width)
            }
            if let language = syntax.treeSitter {
                view.setState(TextViewState(text: text, theme: theme, language: language,
                                            languageProvider: RoomLanguageProvider.shared))
            } else {
                view.setState(TextViewState(text: text, theme: theme))
            }
        }

        func textViewDidChange(_ textView: TextView) {
            let text = textView.text
            lastText = text
            if parent.text != text { parent.text = text }
            report(textView)
        }

        func textViewDidChangeSelection(_ textView: TextView) {
            report(textView)
        }

        private func report(_ textView: TextView) {
            let location = textView.selectedRange.location
            if let position = textView.textLocation(at: location) {
                parent.onSelectionChange(position.lineNumber + 1, position.column + 1)
            }
        }
    }
}

#Preview("편집기 · 라이트") {
    EditorPreview()
}

#Preview("편집기 · 다크") {
    EditorPreview().preferredColorScheme(.dark)
}

private struct EditorPreview: View {
    @State private var text = "import SwiftUI\n\n// 인사\nstruct Hello: View {\n    let count = 3\n    var body: some View { Text(\"안녕\") }\n}\n"
    var body: some View {
        SourceEditor(text: $text, syntax: .code(.swift))
    }
}
