import EditoRoomCore
import SwiftUI

/// HTML 소스 편집 + 미리보기. 폰은 전환, iPad 넓은 화면은 분할.
struct HTMLScreen: View {
    let file: OpenedFile

    var body: some View {
        TextFileHost(file: file) { model in
            HTMLContent(file: file, model: model)
        }
    }
}

private enum HTMLMode: Hashable {
    case source, split, preview
}

private struct HTMLContent: View {
    let file: OpenedFile
    @Bindable var model: TextFileModel

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var chosenMode: HTMLMode?
    @State private var previewHTML = ""
    @State private var line = 1
    @State private var column = 1
    @State private var editor = EditorController()
    @State private var preview = WebPreviewController()

    private var isWide: Bool { sizeClass == .regular }
    private var mode: HTMLMode {
        let mode = chosenMode ?? (isWide ? .split : .preview)
        return (!isWide && mode == .split) ? .source : mode
    }

    private var modeOptions: [(HTMLMode, LocalizedStringKey)] {
        isWide ? [(.source, "소스"), (.split, "분할"), (.preview, "미리보기")]
               : [(.source, "소스"), (.preview, "미리보기")]
    }

    var body: some View {
        VStack(spacing: 0) {
            switch mode {
            case .source:
                sourcePane
            case .preview:
                previewPane
            case .split:
                HStack(spacing: 0) {
                    sourcePane
                    Rectangle().fill(RoomColor.border).frame(width: RoomStroke.hair)
                    previewPane
                }
            }
            if isWide { statusBar }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                let meta = FileMeta.text(for: model)
                TitleBlock(title: file.name, meta: meta.0, metaColor: meta.1, isEdited: model.isDirty)
            }
            ToolbarItem(placement: .topBarTrailing) {
                RoomSegmented(options: modeOptions, selection: Binding(get: { mode }, set: { chosenMode = $0 }))
                    .fixedSize()
            }
            .withoutSharedBackground()
            ToolbarItemGroup(placement: .topBarTrailing) {
                if model.isDirty {
                    SaveButton(model: model)
                }
            }
        }
        .background {
            Button("찾기") { mode == .preview ? preview.find() : editor.find() }
                .keyboardShortcut("f")
                .hidden()
        }
        .task(id: model.text) {
            // 입력을 잠깐 멈추면 미리보기에 반영해요.
            if !previewHTML.isEmpty { try? await Task.sleep(for: .milliseconds(300)) }
            guard !Task.isCancelled else { return }
            previewHTML = model.text.isEmpty ? " " : model.text
        }
    }

    private var sourcePane: some View {
        SourceEditor(text: $model.text, syntax: .html, style: .code, controller: editor) { line, column in
            self.line = line
            self.column = column
        }
    }

    private var previewPane: some View {
        VStack(spacing: 0) {
            HStack(spacing: RoomSpace.space2) {
                RoomIcon(name: "eye", style: .caption)
                Text("미리보기")
                Spacer(minLength: 0)
                Text("입력하면 바로 반영 · 스크립트 차단됨")
            }
            .roomText(.caption)
            .foregroundStyle(RoomColor.inkMuted)
            .lineLimit(1)
            .padding(.horizontal, RoomSpace.space4)
            .frame(minHeight: 32)
            .background(RoomColor.bgSunken)

            WebPreview(html: previewHTML, folder: file.folder ?? file.url.deletingLastPathComponent(), controller: preview,
                        rendersLikeBrowser: true)
                .background(RoomColor.bgApp)
                .clipShape(RoundedRectangle(cornerRadius: isWide ? RoomRadius.md : 0))
                .roomShadow(isWide ? RoomShadow.page : [])
                .padding(isWide ? RoomSpace.space4 : 0)
                .background(RoomColor.bgSunken)
        }
    }

    private var statusBar: some View {
        HStack(spacing: RoomSpace.space3) {
            Text(verbatim: "HTML")
            Text("\(line)행 · \(column)열").monospacedDigit()
            Text(verbatim: model.document.encoding.label)
            Text(verbatim: model.document.lineEnding.label)
            Spacer(minLength: 0)
            Text(verbatim: file.url.deletingLastPathComponent().lastPathComponent + "/" + file.name)
                .truncationMode(.head)
        }
        .roomText(.caption)
        .foregroundStyle(RoomColor.inkMuted)
        .lineLimit(1)
        .padding(.horizontal, RoomSpace.space4)
        .frame(minHeight: 28)
        .background(RoomColor.bgSunken)
        .overlay(alignment: .top) { Rectangle().fill(RoomColor.border).frame(height: RoomStroke.hair) }
    }
}

#Preview("HTML · 라이트") {
    HTMLPreviewHost()
}

#Preview("HTML · 다크") {
    HTMLPreviewHost().preferredColorScheme(.dark)
}

#Preview("HTML · iPad 분할", traits: .landscapeLeft) {
    HTMLPreviewHost()
}

private struct HTMLPreviewHost: View {
    private let file: OpenedFile = {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("index.html")
        try? Data("<!doctype html>\n<h1>안녕하세요</h1>\n<p class=\"lead\">미리보기</p>\n<script>document.body.innerHTML='차단 안 됨'</script>\n".utf8).write(to: url)
        return OpenedFile(id: UUID(), url: url, bookmark: nil, kind: .html, folder: nil)
    }()

    var body: some View {
        NavigationStack { HTMLScreen(file: file) }
            .environment(LibraryStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("p.json")))
            .environment(AppSettings())
    }
}
