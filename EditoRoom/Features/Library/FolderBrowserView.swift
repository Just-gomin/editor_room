import EditoRoomCore
import SwiftUI

/// 폴더 안의 파일 목록. 고르면 그 위에 열어요.
struct FolderBrowserView: View {
    let folder: OpenedFolder
    @Environment(\.fileNavigator) private var navigator
    @Environment(AppSettings.self) private var settings
    @State private var items: [Item] = []
    @State private var loaded = false
    @State private var failed = false

    struct Item: Identifiable {
        let url: URL
        let isFolder: Bool
        let meta: String
        var id: URL { url }
        var name: String { url.lastPathComponent }
    }

    private var sortedItems: [Item] {
        FolderListing.sorted(items, by: settings.folderSort, name: \.name, isFolder: \.isFolder)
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
            Picker(selection: $settings.folderSort) {
                ForEach(FolderSort.allCases) { sort in
                    Text(sort.label).tag(sort)
                }
            } label: {
                Text("정렬")
            }
            .pickerStyle(.inline)
        } label: {
            RoomIcon(name: "arrow.up.arrow.down").frame(width: 44, height: 44)
        }
        .accessibilityLabel(Text("정렬"))
        .accessibilityValue(Text(settings.folderSort.label))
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
                    return Item(url: item, isFolder: attributes.isDirectory, meta: meta)
                }
            }
        }.value
        items = result ?? []
        failed = result == nil
        loaded = true
    }
}

extension FolderSort {
    var label: LocalizedStringKey {
        switch self {
        case .name: "이름"
        case .kind: "종류"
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
    }
}
