import Foundation
import Observation

/// 저장하지 않은 편집 내용의 백업 한 건
public struct BackupRecord: Codable, Identifiable, Equatable, Sendable {
    /// 문서 id(최근 파일 id 또는 새 문서 id)
    public let id: UUID
    public var name: String
    public var text: String
    public var encoding: TextEncoding
    public var lineEnding: LineEnding
    /// 원래 파일의 북마크. 새 문서면 nil.
    public var bookmark: Data?
    public var savedAt: Date

    public init(id: UUID, name: String, text: String, encoding: TextEncoding, lineEnding: LineEnding, bookmark: Data?, savedAt: Date) {
        self.id = id
        self.name = name
        self.text = text
        self.encoding = encoding
        self.lineEnding = lineEnding
        self.bookmark = bookmark
        self.savedAt = savedAt
    }
}

/// 앱 컨테이너 안에 편집 내용을 백업해요. 사용자 파일은 건드리지 않아요.
/// `ids`를 지켜보면 목록이 백업이 생기고 사라지는 걸 바로 따라가요(저장 안 됨 점).
@Observable
public final class BackupStore: @unchecked Sendable {
    public let directory: URL
    /// 지금 백업이 있는 문서 id
    public private(set) var ids: Set<UUID>
    @ObservationIgnored private let lock = NSLock()

    public init(directory: URL) {
        self.directory = directory
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        ids = Set(files.filter { $0.pathExtension == "json" }
            .compactMap { UUID(uuidString: $0.deletingPathExtension().lastPathComponent) })
    }

    private func url(for id: UUID) -> URL {
        directory.appendingPathComponent("\(id.uuidString).json")
    }

    public func save(_ record: BackupRecord) throws {
        let data = try JSONEncoder().encode(record)
        lock.lock()
        defer { lock.unlock() }
        try data.write(to: url(for: record.id), options: .atomic)
        if !ids.contains(record.id) { ids.insert(record.id) }
    }

    public func load(_ id: UUID) -> BackupRecord? {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? Data(contentsOf: url(for: id)) else { return nil }
        return try? JSONDecoder().decode(BackupRecord.self, from: data)
    }

    public func all() -> [BackupRecord] {
        lock.lock()
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        lock.unlock()
        return files
            .filter { $0.pathExtension == "json" }
            .compactMap { UUID(uuidString: $0.deletingPathExtension().lastPathComponent) }
            .compactMap(load)
            .sorted { $0.savedAt > $1.savedAt }
    }

    public func remove(_ id: UUID) {
        lock.lock()
        defer { lock.unlock() }
        try? FileManager.default.removeItem(at: url(for: id))
        if ids.contains(id) { ids.remove(id) }
    }
}
