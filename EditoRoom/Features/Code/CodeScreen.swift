import EditoRoomCore
import SwiftUI
import UIKit

/// 소스 코드 보기·편집(일반 텍스트 파일도 여기서 열어요). csv·json·rtf는 보기와 소스를 오가요.
struct CodeScreen: View {
    let file: OpenedFile

    var body: some View {
        TextFileHost(file: file) { model in
            CodeContent(file: file, model: model)
        }
    }
}

private struct CodeContent: View {
    let file: OpenedFile
    @Bindable var model: TextFileModel

    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var systemScheme
    @State private var isEditing = false
    @State private var language: CodeLanguage?
    @State private var schemeOverride: ColorScheme?
    @State private var line = 1
    @State private var column = 1
    @State private var copied = false
    @State private var editor = EditorController()
    @State private var showsPreview = true
    @State private var isFinding = false

    private var currentLanguage: CodeLanguage { language ?? model.kind.language ?? .plain }
    private var preview: DataPreview? { DataPreview(fileName: file.name) }
    private var isPreviewing: Bool { preview != nil && showsPreview }
    private var editorScheme: ColorScheme { schemeOverride ?? systemScheme }

    var body: some View {
        VStack(spacing: 0) {
            chips
            if let preview, showsPreview {
                DataPreviewView(preview: preview, model: model)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                SourceEditor(text: $model.text, syntax: currentLanguage == .plain ? .plain : .code(currentLanguage),
                             isEditable: isEditing, wrapsLines: settings.codeWrapsLines, style: .code,
                             controller: editor) { line, column in
                    self.line = line
                    self.column = column
                }
                .environment(\.colorScheme, editorScheme)
            }
            // 찾는 동안에는 시스템 찾기 막대에 자리를 비켜 줘요.
            if !isFinding { footer }
        }
        .tracksFindBar(of: [editor], isFinding: $isFinding)
        .overlay(alignment: .bottom) {
            if copied {
                Text("복사했어요")
                    .roomText(.callout)
                    .foregroundStyle(RoomColor.bgApp)
                    .padding(.horizontal, RoomSpace.space4)
                    .padding(.vertical, RoomSpace.space2)
                    .background(RoomColor.ink, in: Capsule())
                    .padding(.bottom, 72)
                    .transition(.opacity)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                let meta = FileMeta.text(for: model, extra: String(localized: "\(TextDocument.lineCount(model.text))줄"))
                TitleBlock(title: file.name, meta: meta.0, metaColor: meta.1, isEdited: model.isDirty)
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if isEditing || preview != nil, model.isDirty {
                    SaveButton(model: model)
                }
                if !isPreviewing {
                    IconButton(systemName: "magnifyingglass", label: "찾기") { editor.find() }
                        .keyboardShortcut("f")
                }
                if isEditing {
                    Button("완료") {
                        editor.endEditing()
                        isEditing = false
                    }
                    .roomText(.callout)
                    .fontWeight(.semibold)
                    .foregroundStyle(RoomColor.primaryStrong)
                    .frame(minWidth: 44, minHeight: 44)
                } else {
                    IconButton(systemName: "pencil", label: "편집") {
                        isEditing = true
                        showsPreview = false
                        // 보기에서 넘어오면 편집기가 만들어진 다음에 커서를 둬요.
                        Task { editor.focus() }
                    }
                    .keyboardShortcut("e")
                    IconButton(systemName: "doc.on.doc", label: "복사") { copyAll() }
                }
            }
        }
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: RoomSpace.space2) {
                if preview != nil {
                    RoomSegmented(options: [(true, "보기"), (false, "소스")], selection: Binding(
                        get: { showsPreview },
                        set: { showsPreview = $0; if $0 { editor.endEditing(); isEditing = false } }
                    ))
                    .fixedSize()
                }
                if !isPreviewing { sourceChips }
            }
            .frame(minHeight: 44)
            .padding(.horizontal, RoomSpace.space4)
        }
        .roomBar(edge: .top)
    }

    @ViewBuilder
    private var sourceChips: some View {
        Menu {
            Picker(selection: Binding(get: { currentLanguage }, set: { language = $0 })) {
                ForEach(CodeLanguage.allCases, id: \.self) { item in
                    Text(verbatim: item.displayName).tag(item)
                }
            } label: {
                Text("언어")
            }
        } label: {
            RoomChip(title: Text(verbatim: currentLanguage.displayName)) {
                Circle()
                    .fill(FileBadge.color(model.kind == .text ? .muted : FileKind.code(currentLanguage).badgeTone(fileName: file.name)))
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityLabel(Text("언어: \(currentLanguage.displayName)"))

        Button {
            settings.codeWrapsLines.toggle()
        } label: {
            RoomChip(title: Text(settings.codeWrapsLines ? "줄바꿈 켬" : "줄바꿈 끔")) {
                RoomIcon(name: "arrow.turn.down.left", style: .caption)
            }
        }
        .buttonStyle(.plain)

        Button {
            schemeOverride = editorScheme == .dark ? .light : .dark
        } label: {
            RoomChip(title: Text(editorScheme == .dark ? "다크" : "라이트")) {
                RoomIcon(name: editorScheme == .dark ? "moon" : "sun.max", style: .caption)
            }
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        HStack(spacing: RoomSpace.space3) {
            if !isPreviewing {
                Text("\(line)행 · \(column)열")
                    .monospacedDigit()
            }
            Text(verbatim: model.document.encoding.label)
            Text(verbatim: model.document.lineEnding.label)
            Spacer(minLength: 0)
            ShareLink(item: file.url) {
                Text("다른 앱으로 열기")
                    .underline()
                    .foregroundStyle(RoomColor.primaryStrong)
                    .frame(minHeight: 44)
            }
        }
        .roomText(.caption)
        .foregroundStyle(RoomColor.inkMuted)
        .lineLimit(1)
        .padding(.horizontal, RoomSpace.space4)
        .background(RoomColor.bgSunken)
        .overlay(alignment: .top) { Rectangle().fill(RoomColor.border).frame(height: RoomStroke.hair) }
    }

    private func copyAll() {
        UIPasteboard.general.string = model.text
        withAnimation { copied = true }
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation { copied = false }
        }
    }
}

#Preview("코드 · 라이트") {
    CodePreviewHost()
}

#Preview("코드 · 다크") {
    CodePreviewHost().preferredColorScheme(.dark)
}

#Preview("코드 · iPad", traits: .landscapeLeft) {
    CodePreviewHost()
}

private struct CodePreviewHost: View {
    private let file: OpenedFile = {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("main.py")
        try? Data("import os\n\n# 할 일 목록\ndef main():\n    items = [\"우유\", 3]\n    return len(items)\n".utf8).write(to: url)
        return OpenedFile(id: UUID(), url: url, bookmark: nil, kind: .code(.python), folder: nil)
    }()

    var body: some View {
        NavigationStack { CodeScreen(file: file) }
            .environment(LibraryStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("p.json")))
            .environment(AppSettings())
    }
}
