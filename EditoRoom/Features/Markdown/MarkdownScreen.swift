import EditoRoomCore
import SwiftUI

/// 마크다운 보기·편집
struct MarkdownScreen: View {
    let file: OpenedFile

    var body: some View {
        TextFileHost(file: file) { model in
            MarkdownContent(file: file, model: model)
        }
    }
}

private enum MarkdownMode: Hashable {
    case view, edit
}

private struct MarkdownContent: View {
    let file: OpenedFile
    @Bindable var model: TextFileModel

    @Environment(AppSettings.self) private var settings
    @Environment(LibraryStore.self) private var library
    @State private var mode: MarkdownMode = .view
    @State private var rendered: RenderedMarkdown?
    @State private var showsOutline = false
    @State private var showsTextSize = false
    @State private var editor = EditorController()
    @State private var preview = WebPreviewController()
    /// 시스템 찾기 막대가 떠 있는 동안에는 아래 막대를 숨겨요.
    @State private var isFinding = false

    private var isFavorite: Bool { library.recent.entry(file.id)?.isFavorite ?? false }

    var body: some View {
        Group {
            switch mode {
            case .view:
                viewer
            case .edit:
                SourceEditor(text: $model.text, syntax: .markdown,
                             style: RoomTextStyle(fontName: RoomTextStyle.code.fontName, size: RoomTextStyle.callout.size,
                                                  lineHeight: RoomTextStyle.docBody.lineHeight - 2, relativeTo: .body),
                             controller: editor)
                    .safeAreaInset(edge: .bottom) {
                        if !isFinding {
                            FormatBar(model: model, editor: editor)
                                .padding(.horizontal, RoomSpace.space3)
                                .padding(.bottom, RoomSpace.space2)
                        }
                    }
            }
        }
        .tracksFindBar(of: [preview, editor], isFinding: $isFinding)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                let meta = FileMeta.text(for: model)
                TitleBlock(title: file.name, meta: meta.0, metaColor: meta.1, isEdited: model.isDirty)
            }
            ToolbarItem(placement: .topBarTrailing) {
                RoomSegmented(options: [(MarkdownMode.view, "보기"), (MarkdownMode.edit, "편집")], selection: $mode)
                    .fixedSize()
            }
            .withoutSharedBackground()
            ToolbarItemGroup(placement: .topBarTrailing) {
                if mode == .edit {
                    // 편집 중에는 캔버스처럼 저장 버튼을 보여 줘요.
                    SaveButton(model: model)
                } else {
                    Menu {
                        Button {
                            find()
                        } label: {
                            Label("문서에서 찾기", systemImage: "magnifyingglass")
                        }
                        ShareLink(item: file.url) {
                            Label("공유", systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        RoomIcon(name: "ellipsis.circle", style: .title)
                            .foregroundStyle(RoomColor.ink)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(Text("더 보기"))
                }
            }
        }
        .background {
            // 외부 키보드 단축키
            Group {
                Button("문서에서 찾기") { find() }.keyboardShortcut("f")
                Button("보기·편집 전환") { mode = mode == .view ? .edit : .view }.keyboardShortcut("e")
            }
            .hidden()
        }
        .task(id: model.text) {
            guard mode == .view || rendered == nil else { return }
            await render()
        }
        .onChange(of: mode) { _, new in
            if new == .view {
                editor.endEditing()
                Task { await render() }
            }
        }
        .sheet(isPresented: $showsOutline) {
            OutlineSheet(headings: rendered?.headings ?? []) { heading in
                showsOutline = false
                preview.scroll(toAnchor: heading.anchor)
            }
            .presentationDetents([.medium, .large])
        }
    }

    private var viewer: some View {
        Group {
            if let rendered {
                WebPreview(html: DocumentStyle.page(body: rendered.html, fontSize: settings.documentFontSize),
                           folder: file.folder ?? file.url.deletingLastPathComponent(), controller: preview,
                           isFinding: isFinding)
                    .ignoresSafeArea(edges: .bottom)
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !isFinding { viewerBar }
        }
        // 아래 막대는 키보드를 따라 올라오지 않아요. 찾은 글자가 가려지지 않게 하는 일은 웹뷰가 해요.
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    private var viewerBar: some View {
        HStack(spacing: 0) {
            BarButton(systemName: "list.bullet.indent", label: "목차") { showsOutline = true }
                .disabled(rendered?.headings.isEmpty ?? true)
            BarButton(systemName: "magnifyingglass", label: "찾기") { find() }
            BarButton(systemName: "textformat.size", label: "글자 크기") { showsTextSize = true }
                .popover(isPresented: $showsTextSize) {
                    TextSizePicker(size: Bindable(settings).documentFontSize)
                        .presentationCompactAdaptation(.popover)
                }
            BarButton(systemName: isFavorite ? "star.fill" : "star", label: "즐겨찾기", isOn: isFavorite) {
                library.toggleFavorite(file.id)
            }
            ShareLink(item: file.url) {
                BarButtonLabel(systemName: "square.and.arrow.up", label: "공유")
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, RoomSpace.space2)
        .roomBar(edge: .bottom)
    }

    private func find() {
        switch mode {
        case .view: preview.find()
        case .edit: editor.find()
        }
    }

    private func render() async {
        let text = model.text
        // 입력이 이어지면 잠깐 기다렸다 그려요.
        if rendered != nil { try? await Task.sleep(for: .milliseconds(250)) }
        guard !Task.isCancelled else { return }
        let result = await Task.detached(priority: .userInitiated) { MarkdownRenderer.render(text) }.value
        guard !Task.isCancelled else { return }
        rendered = result
    }
}

/// 글자 크기 고르기(12~20pt, 짝수)
private struct TextSizePicker: View {
    @Binding var size: Int

    var body: some View {
        HStack(spacing: RoomSpace.space2) {
            IconButton(systemName: "textformat.size.smaller", label: "글자 작게") {
                size = max(AppSettings.fontSizes.first!, size - 2)
            }
            .disabled(size <= AppSettings.fontSizes.first!)
            Text("\(size)pt")
                .roomText(.callout)
                .monospacedDigit()
                .foregroundStyle(RoomColor.ink)
                .frame(minWidth: 48)
            IconButton(systemName: "textformat.size.larger", label: "글자 크게") {
                size = min(AppSettings.fontSizes.last!, size + 2)
            }
            .disabled(size >= AppSettings.fontSizes.last!)
        }
        .padding(.horizontal, RoomSpace.space2)
    }
}

/// 목차
private struct OutlineSheet: View {
    let headings: [MarkdownHeading]
    let onSelect: (MarkdownHeading) -> Void

    var body: some View {
        NavigationStack {
            List(headings) { heading in
                Button {
                    onSelect(heading)
                } label: {
                    Text(verbatim: heading.title)
                        .roomText(heading.level == 1 ? .title : .body)
                        .foregroundStyle(heading.level <= 2 ? RoomColor.ink : RoomColor.inkMuted)
                        .padding(.leading, CGFloat(max(0, heading.level - 1)) * RoomSpace.space4)
                }
                .listRowBackground(RoomColor.bgSurface)
            }
            .listStyle(.plain)
            .navigationTitle(Text("목차"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview("마크다운 · 라이트") {
    MarkdownPreviewHost()
}

#Preview("마크다운 · 다크") {
    MarkdownPreviewHost().preferredColorScheme(.dark)
}

#Preview("마크다운 · iPad", traits: .landscapeLeft) {
    MarkdownPreviewHost()
}

struct MarkdownPreviewHost: View {
    private let file: OpenedFile = {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("README.md")
        try? Data("# 할 일 앱\n\n간단한 **할 일** 목록이에요.\n\n## 설치\n\n```swift\nlet a = 1\n```\n\n- [x] 목록 보기\n- [ ] 동기화\n".utf8).write(to: url)
        return OpenedFile(id: UUID(), url: url, bookmark: nil, kind: .markdown, folder: nil)
    }()

    var body: some View {
        NavigationStack { MarkdownScreen(file: file) }
            .environment(LibraryStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("p.json")))
            .environment(AppSettings())
    }
}
