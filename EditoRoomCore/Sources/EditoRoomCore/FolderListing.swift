import Foundation

/// 폴더 화면의 정렬 기준
public enum FolderSort: String, CaseIterable, Identifiable, Sendable {
    case name, kind

    public var id: String { rawValue }
}

public enum FolderListing {
    /// 폴더 안의 항목을 사람이 읽는 순서(파일 2, 파일 10)로 정렬해요. 숨김 파일은 빼요.
    public static func contents(of folder: URL) throws -> [URL] {
        let urls = try FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        )
        return sorted(urls, by: .name, name: \.lastPathComponent, isFolder: isDirectory)
    }

    /// 폴더를 먼저 두고 정렬해요. 종류순은 문서, 코드, 사진, 영상 순서로 모으고, 같은 종류 안에서는 확장자와 이름순이에요.
    public static func sorted<Item>(_ items: [Item], by sort: FolderSort,
                                    name: (Item) -> String, isFolder: (Item) -> Bool) -> [Item] {
        // 비교할 때마다 파일 정보를 읽지 않도록 키를 먼저 만들어요.
        let keyed = items.map { item in
            let itemName = name(item), folder = isFolder(item)
            let ext = (itemName as NSString).pathExtension.lowercased()
            return (item: item, name: itemName, isFolder: folder,
                    rank: sort == .kind && !folder ? FileKind.detect(fileName: itemName).sortRank : 0,
                    ext: sort == .kind && !folder ? ext : "")
        }
        return keyed.sorted { lhs, rhs in
            if lhs.isFolder != rhs.isFolder { return lhs.isFolder }
            if lhs.rank != rhs.rank { return lhs.rank < rhs.rank }
            if lhs.ext != rhs.ext { return lhs.ext < rhs.ext }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }.map(\.item)
    }

    public static func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
    }

    /// 같은 폴더의 사진들(자기 자신 포함, 이름순)
    public static func siblingImages(of file: URL, in folder: URL) -> [URL] {
        let items = (try? contents(of: folder)) ?? []
        let images = items.filter { FileKind.detect(fileName: $0.lastPathComponent) == .image }
        return images.isEmpty ? [file] : images
    }
}
