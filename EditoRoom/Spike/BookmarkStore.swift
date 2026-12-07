import Foundation

struct RecentEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let name: String
    var bookmark: Data
    let addedAt: Date
}

/// 최근 파일을 북마크로 저장해요. 앱을 다시 켜도 원래 위치의 파일을 다시 열 수 있어요.
@Observable
final class BookmarkStore {
    private(set) var entries: [RecentEntry] = []
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let key: String

    init(defaults: UserDefaults = .standard, key: String = "spike.recent") {
        self.defaults = defaults
        self.key = key
        if let data = defaults.data(forKey: key),
           let saved = try? JSONDecoder().decode([RecentEntry].self, from: data) {
            entries = saved
        }
    }

    func add(_ url: URL) throws {
        let bookmark = try ScopedFile.withAccess(url) {
            try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
        }
        entries.removeAll { $0.name == url.lastPathComponent }
        entries.insert(RecentEntry(id: UUID(), name: url.lastPathComponent, bookmark: bookmark, addedAt: Date()), at: 0)
        entries = Array(entries.prefix(20))
        persist()
    }

    /// 북마크를 URL로 바꿔요. 오래된 북마크면 새로 만들어 저장해요.
    func resolve(_ entry: RecentEntry) throws -> (url: URL, wasStale: Bool) {
        var stale = false
        let url = try URL(resolvingBookmarkData: entry.bookmark, options: [], relativeTo: nil, bookmarkDataIsStale: &stale)
        if stale, let index = entries.firstIndex(where: { $0.id == entry.id }) {
            let fresh = try ScopedFile.withAccess(url) {
                try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
            }
            entries[index].bookmark = fresh
            persist()
        }
        return (url, stale)
    }

    func clear() {
        entries = []
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(entries) {
            defaults.set(data, forKey: key)
        }
    }
}
