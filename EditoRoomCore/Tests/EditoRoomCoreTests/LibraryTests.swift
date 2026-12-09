import Observation
import XCTest
@testable import EditoRoomCore

final class LibraryTests: XCTestCase {
    private func file(_ name: String, folder: String = "todo-app", snippet: String? = nil) -> RecentFile {
        RecentFile(name: name, folder: folder, pathKey: "/\(folder)/\(name)", bookmark: Data(), kind: FileKind.detect(fileName: name), snippet: snippet)
    }

    func testRecordMovesToFrontAndKeepsFavorite() {
        var recent = RecentFiles()
        let readme = recent.record(file("README.md"))
        recent.record(file("main.swift"))
        recent.update(readme.id) { $0.isFavorite = true }
        let again = recent.record(file("README.md"))
        XCTAssertEqual(recent.entries.count, 2)
        XCTAssertEqual(recent.entries.first?.name, "README.md")
        XCTAssertEqual(again.id, readme.id)
        XCTAssertTrue(recent.entries[0].isFavorite)
    }

    func testContainerUUIDIsIgnoredInKeys() {
        let a = "/var/mobile/Containers/Data/Application/9087E60B-76A2-4295-B4DA-BE80DD7EEAC2/Documents/a.md"
        let b = "/var/mobile/Containers/Data/Application/11111111-2222-3333-4444-555555555555/Documents/a.md"
        XCTAssertEqual(LibraryStore.normalizedKey(a), LibraryStore.normalizedKey(b))
        XCTAssertEqual(LibraryStore.normalizedKey("/Users/me/a.md"), "/Users/me/a.md")
    }

    func testNormalizedMergesDuplicates() {
        var old = file("a.md")
        old.pathKey = "/Containers/Data/Application/9087E60B-76A2-4295-B4DA-BE80DD7EEAC2/a.md"
        old.isFavorite = true
        var newer = file("a.md")
        newer.pathKey = "/Containers/Data/Application/11111111-2222-3333-4444-555555555555/a.md"
        let recent = RecentFiles(entries: [newer, old]).normalized(LibraryStore.normalizedKey)
        XCTAssertEqual(recent.entries.count, 1)
        XCTAssertEqual(recent.entries[0].id, newer.id)
        XCTAssertTrue(recent.entries[0].isFavorite)
    }

    func testFilterAndSearch() {
        var recent = RecentFiles()
        recent.record(file("README.md", snippet: "오프라인 우선 할 일 앱"))
        recent.record(file("main.swift"))
        recent.record(file("sunset.png", folder: "Photos"))
        XCTAssertEqual(recent.filtered(.code, query: "").map(\.name), ["main.swift"])
        XCTAssertEqual(recent.filtered(.media, query: "").map(\.name), ["sunset.png"])
        XCTAssertEqual(recent.filtered(.all, query: "오프라인").map(\.name), ["README.md"])
        XCTAssertEqual(recent.filtered(.all, query: "photos").map(\.name), ["sunset.png"])
        XCTAssertTrue(recent.filtered(.favorites, query: "").isEmpty)
    }

    func testLimitKeepsFavorites() {
        var recent = RecentFiles(limit: 2)
        let first = recent.record(file("a.md"))
        recent.update(first.id) { $0.isFavorite = true }
        recent.record(file("b.md"))
        recent.record(file("c.md"))
        XCTAssertEqual(recent.entries.map(\.name), ["c.md", "a.md"])
    }

    func testPersistence() throws {
        var recent = RecentFiles()
        recent.record(file("README.md"))
        let restored = RecentFiles.decode(try recent.encoded())
        XCTAssertEqual(restored.entries, recent.entries)
    }

    func testBackupStore() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BackupStore(directory: dir)
        let record = BackupRecord(id: UUID(), name: "a.md", text: "편집 중", encoding: .utf8, lineEnding: .lf, bookmark: nil, savedAt: Date())
        try store.save(record)
        XCTAssertEqual(store.load(record.id), record)
        XCTAssertEqual(store.all().count, 1)
        store.remove(record.id)
        XCTAssertNil(store.load(record.id))
    }

    /// 목록의 저장 안 됨 점은 ids를 봐요. 저장·삭제를 바로 따라가야 해요.
    func testBackupStoreIDsFollowSaveAndRemove() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BackupStore(directory: dir)
        XCTAssertTrue(store.ids.isEmpty)
        let record = BackupRecord(id: UUID(), name: "a.md", text: "편집 중", encoding: .utf8, lineEnding: .lf, bookmark: nil, savedAt: Date())
        try store.save(record)
        XCTAssertEqual(store.ids, [record.id])
        // 다시 실행했을 때처럼 새로 만들어도 폴더에 있는 백업을 읽어 와요.
        XCTAssertEqual(BackupStore(directory: dir).ids, [record.id])
        store.remove(record.id)
        XCTAssertTrue(store.ids.isEmpty)
        XCTAssertTrue(BackupStore(directory: dir).ids.isEmpty)
    }

    func testBackupStoreIDsChangeIsObserved() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BackupStore(directory: dir)
        let record = BackupRecord(id: UUID(), name: "a.md", text: "편집 중", encoding: .utf8, lineEnding: .lf, bookmark: nil, savedAt: Date())
        try store.save(record)
        let changed = ChangeFlag()
        withObservationTracking { _ = store.ids } onChange: { changed.value = true }
        store.remove(record.id)
        XCTAssertTrue(changed.value)
    }

    func testMetaFormat() {
        XCTAssertEqual(MetaFormat.size(2458), "2.4KB")
        XCTAssertEqual(MetaFormat.size(3_250_000), "3.1MB")
        XCTAssertEqual(MetaFormat.size(512), "512B")
        XCTAssertEqual(MetaFormat.join(["todo-app", nil, "오후 2:02", "", "2.4KB"]), "todo-app · 오후 2:02 · 2.4KB")
        XCTAssertEqual(MetaFormat.duration(84), "1:24")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 15))!
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 14, minute: 2))!
        let wednesday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 9))!
        let ko = Locale(identifier: "ko_KR")
        XCTAssertEqual(MetaFormat.time(today, now: now, calendar: calendar, locale: ko), "오후 2:02")
        XCTAssertEqual(MetaFormat.time(wednesday, now: now, calendar: calendar, locale: ko), "수요일")
    }
}

/// onChange 클로저(@Sendable)에서 바꿀 수 있는 표시. 테스트 안에서 한 스레드로만 써요.
private final class ChangeFlag: @unchecked Sendable {
    var value = false
}
