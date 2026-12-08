import XCTest
@testable import EditoRoomCore

final class FileModelTests: XCTestCase {
    private var dir: URL!

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("EditoRoomCoreTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: dir)
    }

    func testLibraryStorePersistsAcrossLaunches() throws {
        let file = dir.appendingPathComponent("notes.md")
        try Data("# hi".utf8).write(to: file)
        let listURL = dir.appendingPathComponent("library/recent.json")

        let store = LibraryStore(fileURL: listURL)
        let entry = try store.record(url: file, snippet: "# hi")
        store.toggleFavorite(entry.id)

        let reopened = LibraryStore(fileURL: listURL)
        XCTAssertEqual(reopened.entries.count, 1)
        XCTAssertEqual(reopened.entries.first?.name, "notes.md")
        XCTAssertEqual(reopened.entries.first?.kind, .markdown)
        XCTAssertEqual(reopened.entries.first?.isFavorite, true)
        XCTAssertEqual(try reopened.resolve(entry.id).standardizedFileURL.path, file.standardizedFileURL.path)
    }

    func testLibraryStoreRecordsFolders() throws {
        let folder = dir.appendingPathComponent("project")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = LibraryStore(fileURL: dir.appendingPathComponent("recent.json"))
        let entry = try store.record(url: folder)
        XCTAssertTrue(entry.isFolder)
        XCTAssertNil(entry.size)
    }

    @MainActor
    func testEditBackupRestoreAndSave() async throws {
        let file = dir.appendingPathComponent("a.txt")
        try Data("one\r\ntwo\r\n".utf8).write(to: file)
        let backups = BackupStore(directory: dir.appendingPathComponent("backups"))
        let id = UUID()

        // 편집하고 백업만 남긴 채 '강제 종료'
        let first = TextFileModel(id: id, url: file, bookmark: nil, backups: backups)
        await first.load()
        XCTAssertEqual(first.state, .ready)
        XCTAssertEqual(first.text, "one\ntwo\n")
        first.text = "one\nTWO\n"
        XCTAssertTrue(first.isDirty)
        first.flushBackup()
        XCTAssertEqual(try Data(contentsOf: file), Data("one\r\ntwo\r\n".utf8), "원본은 그대로여야 해요")

        // 다시 열면 백업이 되살아나요
        let second = TextFileModel(id: id, url: file, bookmark: nil, backups: backups)
        await second.load()
        XCTAssertEqual(second.text, "one\nTWO\n")
        XCTAssertNotNil(second.restoredBackupAt)
        XCTAssertTrue(second.isDirty)

        // 저장하면 줄바꿈 방식을 지키고 백업을 지워요
        XCTAssertTrue(second.save())
        XCTAssertEqual(try Data(contentsOf: file), Data("one\r\nTWO\r\n".utf8))
        XCTAssertNil(backups.load(id))
        XCTAssertFalse(second.isDirty)
    }

    @MainActor
    func testDiscardRestoredBackup() async throws {
        let file = dir.appendingPathComponent("b.md")
        try Data("saved".utf8).write(to: file)
        let backups = BackupStore(directory: dir.appendingPathComponent("backups"))
        let id = UUID()
        try backups.save(BackupRecord(id: id, name: "b.md", text: "edited", encoding: .utf8, lineEnding: .lf,
                                      bookmark: nil, savedAt: Date()))
        let model = TextFileModel(id: id, url: file, bookmark: nil, backups: backups)
        await model.load()
        XCTAssertEqual(model.text, "edited")
        XCTAssertTrue(backups.ids.contains(id))
        model.discardRestoredBackup()
        XCTAssertEqual(model.text, "saved")
        XCTAssertFalse(model.isDirty)
        XCTAssertNil(backups.load(id))
        XCTAssertFalse(backups.ids.contains(id))
        // 화면을 떠날 때의 백업도 다시 만들지 않아요.
        model.flushBackup()
        XCTAssertFalse(backups.ids.contains(id))
    }

    @MainActor
    func testBinaryFileIsRejected() async throws {
        let file = dir.appendingPathComponent("c.txt")
        try Data([0x00, 0x01, 0x02, 0xFF, 0x00]).write(to: file)
        let model = TextFileModel(id: UUID(), url: file, bookmark: nil,
                                  backups: BackupStore(directory: dir.appendingPathComponent("backups")))
        await model.load()
        XCTAssertEqual(model.state, .notText)
    }
}
