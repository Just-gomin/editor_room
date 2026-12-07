import Foundation

/// 최근에 연 파일이나 폴더 하나. 북마크로 원래 위치를 다시 찾아요.
public struct RecentFile: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    /// 상위 폴더 이름(메타 정보용)
    public var folder: String
    /// 같은 파일인지 가리는 키(표준 경로)
    public var pathKey: String
    public var bookmark: Data
    public var kind: FileKind
    public var isFolder: Bool
    public var size: Int64?
    public var openedAt: Date
    public var isFavorite: Bool
    /// 내용 검색용 앞부분(텍스트 파일만)
    public var snippet: String?

    public init(id: UUID = UUID(), name: String, folder: String, pathKey: String, bookmark: Data, kind: FileKind,
                isFolder: Bool = false, size: Int64? = nil, openedAt: Date = Date(), isFavorite: Bool = false, snippet: String? = nil) {
        self.id = id
        self.name = name
        self.folder = folder
        self.pathKey = pathKey
        self.bookmark = bookmark
        self.kind = kind
        self.isFolder = isFolder
        self.size = size
        self.openedAt = openedAt
        self.isFavorite = isFavorite
        self.snippet = snippet
    }

    public static let snippetLength = 4096
}

public enum LibraryFilter: String, CaseIterable, Identifiable, Sendable {
    case all, documents, code, media, favorites

    public var id: String { rawValue }

    public func matches(_ file: RecentFile) -> Bool {
        switch self {
        case .all: true
        case .documents: !file.isFolder && file.kind.category == .document
        case .code: !file.isFolder && file.kind.category == .code
        case .media: !file.isFolder && file.kind.category == .media
        case .favorites: file.isFavorite
        }
    }
}

/// 최근 파일 목록. JSON 파일 하나에 저장해요.
public struct RecentFiles: Sendable {
    public private(set) var entries: [RecentFile]
    public let limit: Int

    public init(entries: [RecentFile] = [], limit: Int = 100) {
        self.entries = entries
        self.limit = limit
    }

    /// 같은 경로면 앞으로 옮기고 정보를 새로 고쳐요. 즐겨찾기와 id는 지켜요.
    @discardableResult
    public mutating func record(_ file: RecentFile) -> RecentFile {
        var updated = file
        if let index = entries.firstIndex(where: { $0.pathKey == file.pathKey }) {
            let existing = entries.remove(at: index)
            updated = RecentFile(id: existing.id, name: file.name, folder: file.folder, pathKey: file.pathKey,
                                 bookmark: file.bookmark, kind: file.kind, isFolder: file.isFolder, size: file.size,
                                 openedAt: file.openedAt, isFavorite: existing.isFavorite, snippet: file.snippet ?? existing.snippet)
        }
        entries.insert(updated, at: 0)
        if entries.count > limit {
            // 즐겨찾기는 남기고 오래된 것부터 지워요.
            while entries.count > limit, let last = entries.lastIndex(where: { !$0.isFavorite }) {
                entries.remove(at: last)
            }
        }
        return updated
    }

    public mutating func update(_ id: UUID, _ change: (inout RecentFile) -> Void) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        change(&entries[index])
    }

    public mutating func remove(_ id: UUID) {
        entries.removeAll { $0.id == id }
    }

    public func entry(_ id: UUID) -> RecentFile? {
        entries.first { $0.id == id }
    }

    /// 필터와 검색어로 고른 목록. 이름, 폴더, 내용 앞부분에서 찾아요.
    public func filtered(_ filter: LibraryFilter, query: String) -> [RecentFile] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return entries.filter { file in
            guard filter.matches(file) else { return false }
            guard !trimmed.isEmpty else { return true }
            return file.name.localizedCaseInsensitiveContains(trimmed)
                || file.folder.localizedCaseInsensitiveContains(trimmed)
                || (file.snippet?.localizedCaseInsensitiveContains(trimmed) ?? false)
        }
    }

    /// 키 규칙이 바뀐 뒤 불러온 목록을 다시 맞춰요. 같은 키는 가장 최근 것 하나만 남기고 즐겨찾기는 합쳐요.
    public func normalized(_ key: (String) -> String) -> RecentFiles {
        var seen: [String: Int] = [:]
        var result: [RecentFile] = []
        for var file in entries {
            file.pathKey = key(file.pathKey)
            if let index = seen[file.pathKey] {
                if file.isFavorite { result[index].isFavorite = true }
                if result[index].snippet == nil { result[index].snippet = file.snippet }
                continue
            }
            seen[file.pathKey] = result.count
            result.append(file)
        }
        return RecentFiles(entries: result, limit: limit)
    }

    public func encoded() throws -> Data {
        try JSONEncoder().encode(entries)
    }

    public static func decode(_ data: Data) -> RecentFiles {
        RecentFiles(entries: (try? JSONDecoder().decode([RecentFile].self, from: data)) ?? [])
    }
}
