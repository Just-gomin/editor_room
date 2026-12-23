import EditoRoomCore
import SwiftUI

/// iPhone은 한 줄 이동(NavigationStack), iPad 넓은 화면은 목록 + 내용 2단(NavigationSplitView)
struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        @Bindable var model = model
        Group {
            if sizeClass == .regular {
                NavigationSplitView {
                    LibraryView { AdBanner() }
                        .navigationSplitViewColumnWidth(min: 300, ideal: 340, max: 420)
                } detail: {
                    NavigationStack(path: $model.detailPath) {
                        Group {
                            if let selection = model.selection {
                                RouteView(route: selection)
                                    .id(selection)
                            } else {
                                EmptyState(systemName: "doc.text.magnifyingglass", title: "파일을 골라 주세요",
                                           message: "왼쪽 목록에서 고르거나, 파일을 이 창으로 끌어다 놓아요.")
                                    .background(RoomColor.bgSunken)
                            }
                        }
                        .navigationDestination(for: Route.self) { RouteView(route: $0) }
                    }
                }
                .navigationSplitViewStyle(.balanced)
            } else {
                NavigationStack(path: $model.path) {
                    LibraryView { AdBanner() }
                        .navigationDestination(for: Route.self) { RouteView(route: $0) }
                }
            }
        }
        .onAppear { model.setSplit(sizeClass == .regular) }
        .onChange(of: sizeClass) { _, new in model.setSplit(new == .regular) }
        .sheet(isPresented: $model.isShowingSettings) { SettingsView() }
        .onDrop(of: [.item], isTargeted: nil) { model.handleDrop($0) }
        .alert(Text("열 수 없어요"), isPresented: Binding(get: { model.errorMessage != nil },
                                                          set: { if !$0 { model.errorMessage = nil } })) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(verbatim: model.errorMessage ?? "")
        }
    }
}

/// 경로 → 화면. 파일 종류마다 다른 화면을 열어요.
struct RouteView: View {
    let route: Route

    var body: some View {
        switch route {
        case .folder(let folder):
            FolderBrowserView(folder: folder)
        case .file(let file):
            switch file.kind {
            case .markdown: MarkdownScreen(file: file)
            case .html: HTMLScreen(file: file)
            case .code, .text: CodeScreen(file: file)
            case .pdf: PDFScreen(file: file)
            case .image: ImageScreen(file: file)
            case .video, .audio: VideoScreen(file: file)
            case .unknown: UnsupportedScreen(file: file)
            }
        }
    }
}

/// 아직 열 수 없는 형식. 텍스트로 열거나 다른 앱으로 보내요.
struct UnsupportedScreen: View {
    let file: OpenedFile
    @State private var asText = false

    var body: some View {
        if asText {
            CodeScreen(file: file)
        } else {
            VStack(spacing: RoomSpace.space4) {
                EmptyState(systemName: "doc.questionmark", title: "이 형식은 아직 볼 수 없어요",
                           message: "텍스트로 열어 보거나 다른 앱으로 보낼 수 있어요.")
                    .frame(maxHeight: 280)
                Button("텍스트로 열기") { asText = true }
                    .buttonStyle(PrimaryButtonStyle())
                ShareLink(item: file.url) {
                    Text("다른 앱으로 열기")
                        .roomText(.callout)
                        .underline()
                        .foregroundStyle(RoomColor.primaryStrong)
                        .frame(minHeight: 44)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoomColor.bgApp)
            .navigationTitle(Text(verbatim: file.name))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
