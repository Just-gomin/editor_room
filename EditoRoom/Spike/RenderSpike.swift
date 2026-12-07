import SwiftUI

struct RenderSpike: View {
    enum Mode: String, CaseIterable { case markdown = "마크다운", html = "HTML" }

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var mode: Mode = .markdown
    @State private var source = MarkdownHTML.sampleMarkdown
    @State private var rendered = ""
    @State private var showPreview = false
    @State private var allowScripts = false
    @State private var lastEdit: Date?
    @State private var latencyMs: Double?
    @State private var probe: String?
    @State private var debounce: Task<Void, Never>?
    @FocusState private var editing: Bool

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: RoomSpace.space1) {
                Picker("종류", selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                MetricRow(label: "입력 → 화면 갱신", value: latencyMs.map { String(format: "%.0fms", $0) } ?? "입력해 보세요",
                          ok: latencyMs.map { $0 <= 300 })
                if mode == .html {
                    Toggle("스크립트 허용(비교용)", isOn: $allowScripts)
                        .roomText(.callout)
                        .foregroundStyle(RoomColor.ink)
                        .frame(minHeight: 44)
                    MetricRow(label: "스크립트", value: probe ?? "-",
                              ok: probe.map { allowScripts ? $0 == "스크립트 실행됨" : $0 == "스크립트 꺼짐" })
                }
                if sizeClass != .regular {
                    SpikeButton(showPreview ? "소스 보기" : "미리보기 보기") {
                        editing = false
                        showPreview.toggle()
                    }
                }
            }
            .padding(RoomSpace.space4)
            .background(RoomColor.bgSunken)

            if sizeClass == .regular {
                HStack(spacing: 0) {
                    editor
                    Rectangle().fill(RoomColor.border).frame(width: RoomStroke.hair)
                    preview
                }
            } else {
                ZStack {
                    preview.opacity(showPreview ? 1 : 0)
                    editor.opacity(showPreview ? 0 : 1)
                }
            }
        }
        .navigationTitle("4. 마크다운·HTML")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { renderNow() }
        .onChange(of: mode) { _, newMode in
            source = newMode == .markdown ? MarkdownHTML.sampleMarkdown : MarkdownHTML.sampleHTML
            latencyMs = nil
            probe = nil
            renderNow()
        }
        .onChange(of: colorScheme) { _, _ in renderNow() }
        .onChange(of: allowScripts) { _, _ in probe = nil }
    }

    private var editor: some View {
        TextEditor(text: $source)
            .focused($editing)
            .roomText(.code)
            .foregroundStyle(RoomColor.ink)
            .scrollContentBackground(.hidden)
            .padding(RoomSpace.space2)
            .background(RoomColor.bgSurface)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .onChange(of: source) { _, _ in
                lastEdit = Date()
                debounce?.cancel()
                debounce = Task {
                    try? await Task.sleep(for: .milliseconds(150))
                    if !Task.isCancelled { renderNow() }
                }
            }
    }

    private var preview: some View {
        HTMLPreview(html: rendered, allowScripts: allowScripts) { finished, scriptText in
            probe = scriptText
            if let lastEdit {
                latencyMs = finished.timeIntervalSince(lastEdit) * 1000
                self.lastEdit = nil
            }
        }
        // 스크립트 설정은 웹뷰를 만들 때만 정해져서, 바꾸면 새로 만들어요.
        .id(allowScripts)
        .background(RoomColor.bgSurface)
    }

    private func renderNow() {
        switch mode {
        case .markdown:
            rendered = MarkdownHTML.page(body: MarkdownHTML.body(from: source), dark: colorScheme == .dark)
        case .html:
            rendered = source
        }
    }
}
