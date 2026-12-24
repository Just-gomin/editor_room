import Foundation
import Observation

/// 최근 파일 목록을 들고, 바뀔 때마다 JSON 파일로 저장해요.
@Observable
public final class LibraryStore {
    public private(set) var recent: RecentFiles
    @ObservationIgnored private let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
        if let data = try? Data(contentsOf: fileURL) {
            recent = RecentFiles.decode(data).normalized(Self.normalizedKey)
        } else {
            recent = RecentFiles()
        }
    }

    public var entries: [RecentFile] { recent.entries }

    /// 파일이나 폴더를 최근 목록에 올려요. 접근 권한이 열린 상태에서 불러야 북마크를 만들 수 있어요.
    @discardableResult
    public func record(url: URL, snippet: String? = nil, now: Date = Date()) throws -> RecentFile {
        let bookmark = try ScopedFile.bookmark(for: url)
        let attributes = ScopedFile.attributes(of: url)
        let name = url.lastPathComponent
        let entry = RecentFile(
            name: name,
            folder: url.deletingLastPathComponent().lastPathComponent,
            pathKey: Self.pathKey(url),
            bookmark: bookmark,
            kind: attributes.isDirectory ? .unknown : FileKind.detect(fileName: name),
            isFolder: attributes.isDirectory,
            size: attributes.isDirectory ? nil : attributes.size,
            openedAt: now,
            snippet: snippet.map { String($0.prefix(RecentFile.snippetLength)) }
        )
        let recorded = recent.record(entry)
        persist()
        return recorded
    }

    public func entry(forPath url: URL) -> RecentFile? {
        let key = Self.pathKey(url)
        return recent.entries.first { $0.pathKey == key }
    }

    /// 파일마다 마지막으로 연 시각(키는 `pathKey`)
    public var openedDates: [String: Date] {
        Dictionary(recent.entries.map { ($0.pathKey, $0.openedAt) }, uniquingKeysWith: max)
    }

    /// 같은 파일이면 같은 키(심볼릭 링크와 /private 접두어를 풀어요).
    /// 앱 컨테이너 경로의 UUID는 다시 설치하거나 업데이트하면 바뀌어서 키에서 빼요.
    public static func pathKey(_ url: URL) -> String {
        normalizedKey(url.standardizedFileURL.resolvingSymlinksInPath().path)
    }

    static func normalizedKey(_ path: String) -> String {
        path.replacingOccurrences(
            of: #"/Containers/(Data/Application|Shared/AppGroup)/[0-9A-Fa-f-]{36}"#,
            with: "/Containers/$1/~",
            options: .regularExpression
        )
    }

    public func setSnippet(_ id: UUID, _ text: String) {
        recent.update(id) { $0.snippet = String(text.prefix(RecentFile.snippetLength)) }
        persist()
    }

    /// 저장한 뒤 크기와 내용 앞부분을 새로 고쳐요.
    public func didSave(_ id: UUID, size: Int64?, text: String, now: Date = Date()) {
        recent.update(id) {
            $0.size = size
            $0.openedAt = now
            $0.snippet = String(text.prefix(RecentFile.snippetLength))
        }
        persist()
    }

    public func toggleFavorite(_ id: UUID) {
        recent.update(id) { $0.isFavorite.toggle() }
        persist()
    }

    public func remove(_ id: UUID) {
        recent.remove(id)
        persist()
    }

    /// 북마크로 원래 위치를 찾아요. 오래된 북마크는 새로 만들어 저장해요.
    public func resolve(_ id: UUID) throws -> URL {
        guard let entry = recent.entry(id) else { throw CocoaError(.fileNoSuchFile) }
        let (url, stale) = try ScopedFile.resolve(entry.bookmark)
        if stale, let fresh = try? ScopedFile.bookmark(for: url) {
            recent.update(id) { $0.bookmark = fresh }
            persist()
        }
        return url
    }

    private func persist() {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try recent.encoded().write(to: fileURL, options: .atomic)
        } catch {
            // 목록 저장 실패는 다음 변경 때 다시 시도해요.
        }
    }
}
