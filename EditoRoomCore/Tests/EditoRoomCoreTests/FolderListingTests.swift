import XCTest
@testable import EditoRoomCore

final class FolderListingTests: XCTestCase {
    private func day(_ value: Int) -> Date { Date(timeIntervalSinceReferenceDate: Double(value) * 86_400) }

    private func names(_ items: [FolderItemInfo], _ key: FolderSort.Key, reversed: Bool = false) -> [String] {
        FolderListing.sorted(items, by: FolderSort(key: key, isReversed: reversed)) { $0 }.map(\.name)
    }

    func testNameSortPutsFoldersFirstAndReadsNumbers() {
        let items = ["파일 10.md", "파일 1.png", "파일 2.md"].map { FolderItemInfo(name: $0, isFolder: false) }
            + ["나", "가"].map { FolderItemInfo(name: $0, isFolder: true) }
        XCTAssertEqual(names(items, .name), ["가", "나", "파일 1.png", "파일 2.md", "파일 10.md"])
        XCTAssertEqual(names(items, .name, reversed: true), ["나", "가", "파일 10.md", "파일 2.md", "파일 1.png"])
    }

    func testDateSortsStartWithNewestAndKeepFoldersFirst() {
        let items = [
            FolderItemInfo(name: "a.md", isFolder: false, modifiedAt: day(1), createdAt: day(9)),
            FolderItemInfo(name: "b.md", isFolder: false, modifiedAt: day(3), createdAt: day(7)),
            FolderItemInfo(name: "old", isFolder: true, modifiedAt: day(0), createdAt: day(0)),
            FolderItemInfo(name: "new", isFolder: true, modifiedAt: day(2), createdAt: day(2)),
        ]
        XCTAssertEqual(names(items, .modified), ["new", "old", "b.md", "a.md"])
        XCTAssertEqual(names(items, .modified, reversed: true), ["old", "new", "a.md", "b.md"])
        XCTAssertEqual(names(items, .created), ["new", "old", "a.md", "b.md"])
    }

    func testNeverOpenedFilesStayLastInBothOrders() {
        let items = [
            FolderItemInfo(name: "c.md", isFolder: false),
            FolderItemInfo(name: "a.md", isFolder: false, openedAt: day(1)),
            FolderItemInfo(name: "d.md", isFolder: false, openedAt: day(2)),
            FolderItemInfo(name: "b.md", isFolder: false),
        ]
        XCTAssertEqual(names(items, .opened), ["d.md", "a.md", "b.md", "c.md"])
        XCTAssertEqual(names(items, .opened, reversed: true), ["a.md", "d.md", "b.md", "c.md"])
    }

    func testSizeSortKeepsFoldersInNameOrderAndBreaksTiesByName() {
        let items = [
            FolderItemInfo(name: "b", isFolder: true, size: 1),
            FolderItemInfo(name: "a", isFolder: true, size: 9),
            FolderItemInfo(name: "z.md", isFolder: false, size: 5),
            FolderItemInfo(name: "y.md", isFolder: false, size: 5),
            FolderItemInfo(name: "x.md", isFolder: false, size: 8),
        ]
        XCTAssertEqual(names(items, .size), ["a", "b", "x.md", "y.md", "z.md"])
        XCTAssertEqual(names(items, .size, reversed: true), ["a", "b", "y.md", "z.md", "x.md"])
    }

    func testSelectingAnotherKeyResetsOrder() {
        var sort = FolderSort(key: .name, isReversed: true)
        sort.select(.name)
        XCTAssertEqual(sort, FolderSort(key: .name, isReversed: true))
        sort.select(.size)
        XCTAssertEqual(sort, FolderSort(key: .size))
    }

    func testContentsSkipsHiddenFiles() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("sub"), withIntermediateDirectories: true)
        for name in ["b.md", "a.png", ".hidden"] { try Data().write(to: dir.appendingPathComponent(name)) }
        XCTAssertEqual(try FolderListing.contents(of: dir).map(\.lastPathComponent), ["sub", "a.png", "b.md"])
    }
}
