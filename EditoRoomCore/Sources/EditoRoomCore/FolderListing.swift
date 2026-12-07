import Foundation

public enum FolderListing {
    /// 폴더 안의 항목을 사람이 읽는 순서(파일 2, 파일 10)로 정렬해요. 숨김 파일은 빼요.
    public static func contents(of folder: URL) throws -> [URL] {
        let urls = try FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        )
        return urls.sorted { lhs, rhs in
            let l = isDirectory(lhs), r = isDirectory(rhs)
            if l != r { return l }
            return lhs.lastPathComponent.localizedStandardCompare(rhs.lastPathComponent) == .orderedAscending
        }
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
