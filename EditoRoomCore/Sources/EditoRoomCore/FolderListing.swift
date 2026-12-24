import Foundation

/// 폴더 화면의 정렬: 기준과 순서
public struct FolderSort: Equatable, Sendable {
    public enum Key: String, CaseIterable, Identifiable, Sendable {
        case name, modified, created, opened, size

        public var id: String { rawValue }
    }

    public private(set) var key: Key
    /// 기본 순서(이름은 가나다순, 날짜는 최신순, 크기는 큰 것부터)를 뒤집어요.
    public var isReversed: Bool

    public init(key: Key = .name, isReversed: Bool = false) {
        self.key = key
        self.isReversed = isReversed
    }

    /// 기준을 바꾸면 그 기준의 기본 순서로 시작해요.
    public mutating func select(_ key: Key) {
        guard key != self.key else { return }
        self = FolderSort(key: key)
    }
}

/// 정렬에 쓰는 항목 정보
public struct FolderItemInfo: Sendable {
    public var name: String
    public var isFolder: Bool
    public var modifiedAt: Date?
    public var createdAt: Date?
    public var openedAt: Date?
    public var size: Int64?

    public init(name: String, isFolder: Bool, modifiedAt: Date? = nil, createdAt: Date? = nil,
                openedAt: Date? = nil, size: Int64? = nil) {
        self.name = name
        self.isFolder = isFolder
        self.modifiedAt = modifiedAt
        self.createdAt = createdAt
        self.openedAt = openedAt
        self.size = size
    }
}

public enum FolderListing {
    /// 폴더 안의 항목을 사람이 읽는 순서(파일 2, 파일 10)로 정렬해요. 숨김 파일은 빼요.
    public static func contents(of folder: URL) throws -> [URL] {
        let urls = try FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey, .creationDateKey],
            options: [.skipsHiddenFiles]
        )
        return sorted(urls, by: FolderSort()) { FolderItemInfo(name: $0.lastPathComponent, isFolder: isDirectory($0)) }
    }

    /// 폴더를 항상 먼저 두고, 폴더끼리·파일끼리 정렬해요.
    /// 값이 없는 항목은 순서와 상관없이 뒤에 두고, 값이 같으면 이름순이에요. 폴더는 크기와 열어본 날짜를 쓰지 않아요.
    public static func sorted<Item>(_ items: [Item], by sort: FolderSort, info: (Item) -> FolderItemInfo) -> [Item] {
        // 비교할 때마다 정보를 만들지 않도록 키를 먼저 만들어요.
        let keyed = items.map { item in
            let info = info(item)
            return (item: item, name: info.name, isFolder: info.isFolder, value: value(of: info, for: sort.key))
        }
        return keyed.sorted { lhs, rhs in
            if lhs.isFolder != rhs.isFolder { return lhs.isFolder }
            if (lhs.value == nil) != (rhs.value == nil) { return lhs.value != nil }
            if let left = lhs.value, let right = rhs.value, left != right {
                return sort.isReversed ? left < right : left > right
            }
            let order = lhs.name.localizedStandardCompare(rhs.name)
            return order == (sort.key == .name && sort.isReversed ? .orderedDescending : .orderedAscending)
        }.map(\.item)
    }

    private static func value(of info: FolderItemInfo, for key: FolderSort.Key) -> Double? {
        switch key {
        case .name: nil
        case .modified: info.modifiedAt?.timeIntervalSinceReferenceDate
        case .created: info.createdAt?.timeIntervalSinceReferenceDate
        case .opened: info.isFolder ? nil : info.openedAt?.timeIntervalSinceReferenceDate
        case .size: info.isFolder ? nil : info.size.map(Double.init)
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
