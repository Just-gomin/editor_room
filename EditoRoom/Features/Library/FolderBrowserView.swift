import EditoRoomCore
import SwiftUI

/// 폴더 안의 파일 목록. 고르면 그 위에 열어요.
struct FolderBrowserView: View {
    let folder: OpenedFolder
    @Environment(\.fileNavigator) private var navigator
    @Environment(AppSettings.self) private var settings
    @Environment(LibraryStore.self) private var library
    @State private var items: [Item] = []
    @State private var loaded = false
    @State private var failed = false

    struct Item: Identifiable {
        let url: URL
        let attributes: ScopedFile.Attributes
        let pathKey: String
        let meta: String
        var id: URL { url }
        var name: String { url.lastPathComponent }
        var isFolder: Bool { attributes.isDirectory }
    }

    private var sortedItems: [Item] {
        let sort = settings.folderSort
        let opened = sort.key == .opened ? library.openedDates : [:]
        return FolderListing.sorted(items, by: sort) { item in
            FolderItemInfo(name: item.name, isFolder: item.isFolder, modifiedAt: item.attributes.modifiedAt,
                           createdAt: item.attributes.createdAt, openedAt: opened[item.pathKey], size: item.attributes.size)
        }
    }

    var body: some View {
        List {
            if loaded, items.isEmpty {
                EmptyState(systemName: failed ? "lock" : "folder",
                           title: failed ? "폴더를 읽을 수 없어요" : "빈 폴더예요",
                           message: failed ? "파일 앱에서 폴더를 다시 골라 주세요." : nil)
                    .padding(.top, RoomSpace.space6 * 2)
                    .frame(maxWidth: .infinity)
                    .listRowSeparator(.hidden)
                    .listRowBackground(RoomColor.bgApp)
            } else {
                ForEach(sortedItems) { item in
                    Button {
                        navigator.openInFolder(item.url, folder.url)
                    } label: {
                        LibraryRow(name: item.name, kind: FileKind.detect(fileName: item.name),
                                   isFolder: item.isFolder, meta: item.meta)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(RoomColor.bgApp)
                    .listRowSeparatorTint(RoomColor.border)
                    .listRowSeparator(.hidden, edges: .top)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(RoomColor.bgApp)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                TitleBlock(title: folder.name, meta: loaded ? Text("항목 \(items.count)개") : nil)
            }
            ToolbarItem(placement: .topBarTrailing) { sortMenu }
        }
        .task { await load() }
        .refreshable { await load() }
    }

    private var sortMenu: some View {
        @Bindable var settings = settings
        return Menu {
            Picker(selection: Binding(get: { settings.folderSort.key }, set: { settings.folderSort.select($0) })) {
                ForEach(FolderSort.Key.allCases) { key in
                    Text(key.label).tag(key)
                }
            } label: {
                Text("정렬 기준")
            }
            .pickerStyle(.inline)
            Picker(selection: $settings.folderSort.isReversed) {
                ForEach([false, true], id: \.self) { isReversed in
                    Text(settings.folderSort.key.orderLabel(isReversed: isReversed)).tag(isReversed)
                }
            } label: {
                Text("순서")
            }
            .pickerStyle(.inline)
        } label: {
            RoomIcon(name: "arrow.up.arrow.down").frame(width: 44, height: 44)
        }
        .accessibilityLabel(Text("정렬"))
        .accessibilityValue(Text(settings.folderSort.key.label) + Text(verbatim: ", ")
            + Text(settings.folderSort.key.orderLabel(isReversed: settings.folderSort.isReversed)))
    }

    private func load() async {
        let url = folder.url
        let result: [Item]? = await Task.detached {
            ScopedFile.withAccess(url) {
                guard let urls = try? FolderListing.contents(of: url) else { return nil }
                return urls.map { item in
                    let attributes = ScopedFile.attributes(of: item)
                    let meta = MetaFormat.join([
                        attributes.isDirectory ? String(localized: "폴더") : nil,
                        attributes.modifiedAt.map { MetaFormat.time($0) },
                        attributes.isDirectory ? nil : attributes.size.map(MetaFormat.size),
                    ])
                    return Item(url: item, attributes: attributes, pathKey: LibraryStore.pathKey(item), meta: meta)
                }
            }
        }.value
        items = result ?? []
        failed = result == nil
        loaded = true
    }
}

extension FolderSort.Key {
    var label: LocalizedStringKey {
        switch self {
        case .name: "이름"
        case .modified: "수정한 날짜"
        case .created: "만든 날짜"
        case .opened: "최근 열어본 날짜"
        // '크기'는 사진 정보에서 가로·세로 크기로 쓰고 있어서 키를 나눠요.
        case .size: "folderSort.size"
        }
    }

    func orderLabel(isReversed: Bool) -> LocalizedStringKey {
        switch self {
        case .name: isReversed ? "역순" : "가나다순"
        case .modified, .created, .opened: isReversed ? "오래된순" : "최신순"
        case .size: isReversed ? "작은 것부터" : "큰 것부터"
        }
    }
}

#Preview("폴더 · 라이트") {
    FolderPreview()
}

#Preview("폴더 · 다크") {
    FolderPreview().preferredColorScheme(.dark)
}

#Preview("폴더 · iPad", traits: .landscapeLeft) {
    FolderPreview()
}

private struct FolderPreview: View {
    private let folder: OpenedFolder = {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("preview-folder")
        try? FileManager.default.createDirectory(at: dir.appendingPathComponent("images"), withIntermediateDirectories: true)
        for name in ["README.md", "a.png", "b.swift", "clip.mp4", "index.html"] {
            try? Data("sample".utf8).write(to: dir.appendingPathComponent(name))
        }
        return OpenedFolder(url: dir)
    }()

    var body: some View {
        NavigationStack { FolderBrowserView(folder: folder) }
            .environment(AppSettings())
            .environment(LibraryStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("p.json")))
    }
}
