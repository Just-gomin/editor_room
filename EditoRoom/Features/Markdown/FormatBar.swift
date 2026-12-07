import EditoRoomCore
import SwiftUI

/// 마크다운 서식 막대(떠 있는 흰 막대, 40pt 버튼)
struct FormatBar: View {
    let model: TextFileModel
    let editor: EditorController

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                glyph("H", label: "제목", format: .heading, weight: .bold)
                icon("bold", label: "굵게", format: .bold).keyboardShortcut("b")
                icon("italic", label: "기울임", format: .italic).keyboardShortcut("i")
                icon("list.bullet", label: "목록", format: .bulletList)
                icon("checklist", label: "체크박스", format: .checkbox)
                icon("chevron.left.forwardslash.chevron.right", label: "코드", format: .code)
                icon("link", label: "링크", format: .link).keyboardShortcut("k")
                Rectangle().fill(RoomColor.border).frame(width: RoomStroke.hair, height: 24)
                    .padding(.horizontal, RoomSpace.space1)
                Button {
                    editor.undo()
                } label: {
                    RoomIcon(name: "arrow.uturn.backward", style: .body)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(FormatButtonStyle())
                .accessibilityLabel(Text("실행 취소"))
            }
            .padding(.horizontal, RoomSpace.space1)
        }
        .frame(height: 48)
        .background(RoomColor.bgSurface, in: RoundedRectangle(cornerRadius: RoomRadius.lg))
        .overlay(RoundedRectangle(cornerRadius: RoomRadius.lg).strokeBorder(RoomColor.border, lineWidth: RoomStroke.hair))
        .roomShadow(RoomShadow.pop)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func apply(_ format: MarkdownFormat) {
        let original = model.text
        let edit = format.apply(to: original, selection: editor.selectedRange)
        editor.apply(edit, replacing: original)
        editor.focus()
    }

    private func glyph(_ letter: String, label: LocalizedStringKey, format: MarkdownFormat,
                       weight: Font.Weight = .regular) -> some View {
        Button {
            apply(format)
        } label: {
            Text(verbatim: letter)
                .roomText(.body)
                .fontWeight(weight)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(FormatButtonStyle())
        .accessibilityLabel(Text(label))
    }

    private func icon(_ name: String, label: LocalizedStringKey, format: MarkdownFormat) -> some View {
        Button {
            apply(format)
        } label: {
            RoomIcon(name: name, style: .body)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(FormatButtonStyle())
        .accessibilityLabel(Text(label))
    }
}

private struct FormatButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(RoomColor.ink)
            .background(configuration.isPressed ? RoomColor.bgSubtle : .clear, in: RoundedRectangle(cornerRadius: RoomRadius.md))
            .contentShape(Rectangle())
    }
}
