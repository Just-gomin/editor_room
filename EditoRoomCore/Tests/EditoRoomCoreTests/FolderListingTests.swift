import XCTest
@testable import EditoRoomCore

final class FolderListingTests: XCTestCase {
    private func sort(_ names: [String], by sort: FolderSort) -> [String] {
        // 이름이 /로 끝나면 폴더로 봐요.
        FolderListing.sorted(names, by: sort, name: { $0 }, isFolder: { $0.hasSuffix("/") })
    }

    func testNameSortPutsFoldersFirstAndReadsNumbers() {
        XCTAssertEqual(sort(["파일 10.md", "파일 1.png", "z/", "파일 2.md", "파일 3.mp4"], by: .name),
                       ["z/", "파일 1.png", "파일 2.md", "파일 3.mp4", "파일 10.md"])
    }

    func testKindSortGroupsThenUsesName() {
        XCTAssertEqual(sort(["a.mp3", "b.mov", "2.png", "main.swift", "10.png", "zip.zip", "notes.txt", "a.py", "index.html", "guide.pdf", "README.md", "src/"], by: .kind),
                       ["src/", "README.md", "index.html", "notes.txt", "guide.pdf", "a.py", "main.swift", "2.png", "10.png", "b.mov", "a.mp3", "zip.zip"])
    }

    func testKindSortIgnoresExtensionCase() {
        XCTAssertEqual(sort(["b.png", "c.PNG", "a.PNG"], by: .kind), ["a.PNG", "b.png", "c.PNG"])
    }

    func testKindSortKeepsFoldersInNameOrder() {
        XCTAssertEqual(sort(["b.app/", "a.zip/", "c/"], by: .kind), ["a.zip/", "b.app/", "c/"])
    }

    func testContentsSkipsHiddenFiles() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("sub"), withIntermediateDirectories: true)
        for name in ["b.md", "a.png", ".hidden"] { try Data().write(to: dir.appendingPathComponent(name)) }
        XCTAssertEqual(try FolderListing.contents(of: dir).map(\.lastPathComponent), ["sub", "a.png", "b.md"])
    }
}
