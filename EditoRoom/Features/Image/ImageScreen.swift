import EditoRoomCore
import SwiftUI

/// 사진 보기: 확대·축소, 회전, 같은 폴더 사진 넘기기, 정보
struct ImageScreen: View {
    let file: OpenedFile

    @Environment(LibraryStore.self) private var library
    @State private var images: [URL] = []
    @State private var current: URL?
    @State private var rotations: [URL: Int] = [:]
    @State private var zoom = 100
    @State private var info: ImageLoader.Info?
    @State private var showsInfo = false

    private var index: Int { images.firstIndex(of: current ?? file.url) ?? 0 }
    private var currentURL: URL { current ?? file.url }
    private var isFavorite: Bool { library.entry(forPath: currentURL)?.isFavorite ?? false }

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: Binding(get: { currentURL }, set: { current = $0 })) {
                ForEach(images.isEmpty ? [file.url] : images, id: \.self) { url in
                    ImagePage(url: url, quarterTurns: rotations[url] ?? 0) { value in
                        if url == currentURL { zoom = value }
                    }
                    .tag(url)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .overlay(alignment: .top) {
                Text(verbatim: "\(zoom)%")
                    .roomText(.caption)
                    .monospacedDigit()
                    .foregroundStyle(RoomColor.onPrimary)
                    .padding(.horizontal, RoomSpace.space3)
                    .padding(.vertical, RoomSpace.space1)
                    .background(RoomColor.ink.opacity(0.6), in: Capsule())
                    .padding(.top, RoomSpace.space2)
                    .environment(\.colorScheme, .light)
                    .accessibilityLabel(Text("배율 \(zoom)퍼센트"))
            }
            infoRow
            if images.count > 1 { thumbnails }
            toolbar
        }
        .background(RoomColor.bgMedia)
        .environment(\.colorScheme, .dark)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(RoomColor.bgMedia, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                TitleBlock(title: currentURL.lastPathComponent,
                           meta: Text(verbatim: MetaFormat.join([
                               images.count > 1 ? "\(index + 1) / \(images.count)" : nil,
                               (file.folder ?? file.url.deletingLastPathComponent()).lastPathComponent,
                           ])))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ShareLink(item: currentURL) { Label("공유", systemImage: "square.and.arrow.up") }
                    Button { showsInfo = true } label: { Label("정보", systemImage: "info.circle") }
                    Button { rotate() } label: { Label("회전", systemImage: "rotate.right") }
                } label: {
                    RoomIcon(name: "ellipsis.circle").frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("더 보기"))
            }
        }
        .background {
            Group {
                Button("이전 사진") { step(-1) }.keyboardShortcut(.leftArrow, modifiers: [])
                Button("다음 사진") { step(1) }.keyboardShortcut(.rightArrow, modifiers: [])
                Button("회전") { rotate() }.keyboardShortcut("r")
            }
            .hidden()
        }
        .task { await loadSiblings() }
        .task(id: currentURL) {
            zoom = 100
            info = await ImageLoader.info(at: currentURL)
        }
        .sheet(isPresented: $showsInfo) {
            ImageInfoSheet(name: currentURL.lastPathComponent, folder: currentURL.deletingLastPathComponent().lastPathComponent, info: info)
                .presentationDetents([.medium])
        }
    }

    private var infoRow: some View {
        HStack {
            if let info, let w = info.pixelWidth, let h = info.pixelHeight {
                Text(verbatim: MetaFormat.join(["\(w) × \(h)", info.fileSize.map(MetaFormat.size)]))
                    .monospacedDigit()
            }
            Spacer()
            if let date = info?.takenAt ?? info?.modifiedAt {
                Text(date, format: .dateTime.year().month().day().hour().minute())
            }
        }
        .roomText(.caption)
        .foregroundStyle(RoomColor.inkMuted)
        .padding(.horizontal, RoomSpace.space4)
        .frame(minHeight: 32)
    }

    private var thumbnails: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: RoomSpace.space1 + 2) {
                    ForEach(images, id: \.self) { url in
                        Button {
                            current = url
                        } label: {
                            Thumbnail(url: url)
                                .overlay(RoundedRectangle(cornerRadius: RoomRadius.sm)
                                    .strokeBorder(url == currentURL ? RoomColor.wood : .clear, lineWidth: RoomStroke.mark))
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .id(url)
                        .accessibilityLabel(Text(verbatim: url.lastPathComponent))
                    }
                }
                .padding(.horizontal, RoomSpace.space4)
            }
            .frame(height: 48)
            .onChange(of: currentURL) { _, url in
                withAnimation { proxy.scrollTo(url, anchor: .center) }
            }
        }
    }

    private var toolbar: some View {
        HStack(spacing: 0) {
            ShareLink(item: currentURL) {
                BarButtonLabel(systemName: "square.and.arrow.up", label: "공유")
            }
            .buttonStyle(.plain)
            BarButton(systemName: isFavorite ? "star.fill" : "star", label: "즐겨찾기", isOn: isFavorite) {
                toggleFavorite()
            }
            BarButton(systemName: "info.circle", label: "정보") { showsInfo = true }
            BarButton(systemName: "rotate.right", label: "회전") { rotate() }
        }
        .padding(.horizontal, RoomSpace.space2)
        .padding(.top, RoomSpace.space1)
    }

    private func loadSiblings() async {
        guard images.isEmpty else { return }
        let file = file
        let found: [URL] = await Task.detached {
            guard let folder = file.folder else { return [file.url] }
            return ScopedFile.withAccess(folder) { FolderListing.siblingImages(of: file.url, in: folder) }
        }.value
        images = found.contains(file.url) ? found : [file.url]
        current = file.url
    }

    private func step(_ delta: Int) {
        guard !images.isEmpty else { return }
        let next = min(max(0, index + delta), images.count - 1)
        withAnimation { current = images[next] }
    }

    private func rotate() {
        rotations[currentURL, default: 0] += 1
    }

    private func toggleFavorite() {
        if let entry = library.entry(forPath: currentURL) {
            library.toggleFavorite(entry.id)
        } else if let entry = try? library.record(url: currentURL) {
            library.toggleFavorite(entry.id)
        }
    }
}

private struct ImagePage: View {
    let url: URL
    let quarterTurns: Int
    let onZoom: (Int) -> Void
    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        Group {
            if let image {
                ZoomableImage(image: image, quarterTurns: quarterTurns, onZoom: onZoom)
                    .accessibilityLabel(Text(verbatim: url.lastPathComponent))
            } else if failed {
                EmptyState(systemName: "photo.badge.exclamationmark", title: "사진을 열 수 없어요")
            } else {
                ProgressView().tint(RoomColor.inkMuted)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            let screen = UIScreen.main.bounds.size
            let maxPixel = max(screen.width, screen.height) * UIScreen.main.scale * 2
            image = await ImageLoader.image(at: url, maxPixel: min(maxPixel, 6000))
            failed = image == nil
        }
    }
}

private struct Thumbnail: View {
    let url: URL
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            RoomColor.bgSubtle
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            }
        }
        .frame(width: 40, height: 40)
        .clipShape(RoundedRectangle(cornerRadius: RoomRadius.sm))
        .task { image = await ImageLoader.image(at: url, maxPixel: 120) }
    }
}

private struct ImageInfoSheet: View {
    let name: String
    let folder: String
    let info: ImageLoader.Info?

    var body: some View {
        NavigationStack {
            List {
                row("이름", name)
                row("폴더", folder)
                if let info {
                    if let w = info.pixelWidth, let h = info.pixelHeight { row("크기", "\(w) × \(h)") }
                    if let size = info.fileSize { row("파일 크기", MetaFormat.size(size)) }
                    if let taken = info.takenAt {
                        row("찍은 날짜", taken.formatted(date: .long, time: .shortened))
                    }
                    if let modified = info.modifiedAt {
                        row("수정한 날짜", modified.formatted(date: .long, time: .shortened))
                    }
                    if let camera = info.camera { row("카메라", camera) }
                }
            }
            .navigationTitle(Text("정보"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func row(_ label: LocalizedStringKey, _ value: String) -> some View {
        LabeledContent {
            Text(verbatim: value).roomText(.callout).foregroundStyle(RoomColor.inkMuted)
        } label: {
            Text(label).roomText(.callout).foregroundStyle(RoomColor.ink)
        }
    }
}

#Preview("사진 · 다크 배경") {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("preview.png")
    let image = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 300)).image { context in
        UIColor.systemTeal.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 400, height: 300))
    }
    try? image.pngData()?.write(to: url)
    return NavigationStack {
        ImageScreen(file: OpenedFile(id: UUID(), url: url, bookmark: nil, kind: .image, folder: nil))
    }
    .environment(LibraryStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("p.json")))
}
