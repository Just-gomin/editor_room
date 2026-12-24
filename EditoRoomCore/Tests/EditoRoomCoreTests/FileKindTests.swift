import XCTest
@testable import EditoRoomCore

final class FileKindTests: XCTestCase {
    func testDetectsKinds() {
        XCTAssertEqual(FileKind.detect(fileName: "README.md"), .markdown)
        XCTAssertEqual(FileKind.detect(fileName: "landing.HTML"), .html)
        XCTAssertEqual(FileKind.detect(fileName: "main.swift"), .code(.swift))
        XCTAssertEqual(FileKind.detect(fileName: "cart.service.ts"), .code(.typescript))
        XCTAssertEqual(FileKind.detect(fileName: "sunset.HEIC"), .image)
        XCTAssertEqual(FileKind.detect(fileName: "demo.mov"), .video)
        XCTAssertEqual(FileKind.detect(fileName: "notes.txt"), .text)
        XCTAssertEqual(FileKind.detect(fileName: "letter.rtf"), .text)
        XCTAssertEqual(FileKind.detect(fileName: "guide.PDF"), .pdf)
        XCTAssertEqual(FileKind.detect(fileName: "Makefile"), .text)
        for name in ["memo.m4a", "song.MP3", "a.wav", "a.aac", "a.aif", "a.aiff"] {
            XCTAssertEqual(FileKind.detect(fileName: name), .audio, name)
        }
        XCTAssertEqual(FileKind.detect(fileName: "archive.zip"), .unknown)
    }

    func testBadge() {
        XCTAssertEqual(FileKind.badge(fileName: "package.json"), "JSON")
        XCTAssertEqual(FileKind.badge(fileName: "a.markdown"), "MARK")
        XCTAssertEqual(FileKind.badge(fileName: "LICENSE"), "TXT")
    }

    func testCategories() {
        XCTAssertEqual(FileKind.markdown.category, .document)
        XCTAssertEqual(FileKind.code(.go).category, .code)
        XCTAssertEqual(FileKind.video.category, .media)
        XCTAssertEqual(FileKind.audio.category, .media)
        XCTAssertFalse(FileKind.audio.isText)
        XCTAssertTrue(FileKind.html.isText)
        XCTAssertFalse(FileKind.image.isText)
        XCTAssertEqual(FileKind.pdf.category, .document)
        XCTAssertFalse(FileKind.pdf.isText)
    }

    func testFenceNames() {
        XCTAssertEqual(CodeLanguage(fenceName: "Swift"), .swift)
        XCTAssertEqual(CodeLanguage(fenceName: "bash"), .shell)
        XCTAssertEqual(CodeLanguage(fenceName: "js"), .javascript)
        XCTAssertNil(CodeLanguage(fenceName: "mermaid"))
    }
}
