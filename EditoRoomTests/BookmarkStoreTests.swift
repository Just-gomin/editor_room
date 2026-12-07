import XCTest
@testable import EditoRoom

final class BookmarkStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite: String!
    private var file: URL!

    override func setUpWithError() throws {
        suite = "test.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
        file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).md")
        try "# 안녕".write(to: file, atomically: true, encoding: .utf8)
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: file)
    }

    func testBookmarkSurvivesNewStore() throws {
        try BookmarkStore(defaults: defaults).add(file)

        // 앱을 다시 켠 것처럼 새 저장소로 읽어요.
        let reopened = BookmarkStore(defaults: defaults)
        XCTAssertEqual(reopened.entries.count, 1)
        let (url, _) = try reopened.resolve(reopened.entries[0])
        XCTAssertEqual(try ScopedFile.read(url), "# 안녕")
    }

    func testSameFileIsNotDuplicated() throws {
        let store = BookmarkStore(defaults: defaults)
        try store.add(file)
        try store.add(file)
        XCTAssertEqual(store.entries.count, 1)
    }

    func testWriteThenReadRoundTrip() throws {
        try ScopedFile.write("고쳤어요", to: file)
        XCTAssertEqual(try ScopedFile.read(file), "고쳤어요")
    }
}
