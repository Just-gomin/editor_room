import EditoRoomCore
import SwiftUI

/// 폴더 안의 파일 목록. 고르면 그 위에 열어요.
struct FolderBrowserView: View {
    let folder: OpenedFolder
    @Environment(\.fileNavigator) private var navigator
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

    var body: some View {
        ScrollView {
            if loaded, items.isEmpty {
                EmptyState(systemName: failed ? "lock" : "folder",
                           title: failed ? "폴더를 읽을 수 없어요" : "빈 폴더예요",
                           message: failed ? "파일 앱에서 폴더를 다시 골라 주세요." : nil)
                    .padding(.top, RoomSpace.space6 * 2)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        Button {
                            navigator.openInFolder(item.url, folder.url)
                        } label: {
                            LibraryRow(name: item.name, kind: FileKind.detect(fileName: item.name),
                                       isFolder: item.isFolder, meta: item.meta)
                        }
                        .buttonStyle(RowButtonStyle())
                        if index < items.count - 1 {
                            Rectangle().fill(RoomColor.border).frame(height: RoomStroke.hair)
                                .padding(.leading, RoomSpace.space4 + 40 + RoomSpace.space3)
                        }
                    }
                }
                .background(RoomColor.bgSurface)
                .clipShape(RoundedRectangle(cornerRadius: RoomRadius.md))
                .overlay(RoundedRectangle(cornerRadius: RoomRadius.md).strokeBorder(RoomColor.border, lineWidth: RoomStroke.hair))
                .padding(RoomSpace.space4)
            }
        }
        .background(RoomColor.bgApp)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                TitleBlock(title: folder.name, meta: loaded ? Text("항목 \(items.count)개") : nil)
            }
        }
        .task { await load() }
        .refreshable { await load() }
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
