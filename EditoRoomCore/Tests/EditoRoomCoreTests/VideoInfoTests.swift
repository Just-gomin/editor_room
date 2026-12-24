import XCTest
@testable import EditoRoomCore

final class VideoInfoTests: XCTestCase {
    func testCodecNames() {
        XCTAssertEqual(VideoInfo.codecName("avc1"), "H.264")
        XCTAssertEqual(VideoInfo.codecName("hvc1"), "HEVC")
        XCTAssertEqual(VideoInfo.codecName("hev1"), "HEVC")
        XCTAssertEqual(VideoInfo.codecName("apcn"), "ProRes")
        XCTAssertEqual(VideoInfo.codecName("mp4a"), "AAC")
        XCTAssertEqual(VideoInfo.codecName("aac "), "AAC", "iOS는 AAC를 뒤에 공백이 붙은 'aac '로 줘요")
        XCTAssertEqual(VideoInfo.codecName("zzzz"), "zzzz", "모르는 코드는 그대로")
    }

    func testFourCCFromNumber() {
        XCTAssertEqual(VideoInfo.fourCC(0x6176_6331), "avc1")
        XCTAssertEqual(VideoInfo.fourCC(0x6D70_3461), "mp4a")
        XCTAssertEqual(VideoInfo.fourCC(1), "1", "글자가 아니면 숫자로")
    }

    func testFrameRateText() {
        XCTAssertEqual(VideoInfo(frameRate: 30).frameRateText, "30fps")
        XCTAssertEqual(VideoInfo(frameRate: 29.97003).frameRateText, "29.97fps")
        XCTAssertEqual(VideoInfo(frameRate: 59.94006).frameRateText, "59.94fps")
        XCTAssertEqual(VideoInfo(frameRate: 23.976).frameRateText, "23.98fps")
        XCTAssertEqual(VideoInfo(frameRate: 24.5).frameRateText, "24.5fps")
        XCTAssertNil(VideoInfo(frameRate: 0).frameRateText)
    }

    func testResolutionFollowsRotation() {
        XCTAssertEqual(VideoInfo(naturalWidth: 1920, naturalHeight: 1080).resolution, "1920 × 1080")
        XCTAssertEqual(VideoInfo(naturalWidth: 1920, naturalHeight: 1080, isRotatedQuarter: true).resolution, "1080 × 1920")
        XCTAssertNil(VideoInfo(naturalWidth: 0, naturalHeight: 1080).resolution)
    }

    func testCodecText() {
        XCTAssertEqual(VideoInfo(videoCodec: "avc1", audioCodec: "mp4a").codecText, "H.264 / AAC")
        XCTAssertEqual(VideoInfo(videoCodec: "hvc1").codecText, "HEVC")
        XCTAssertNil(VideoInfo().codecText)
    }

    func testRowsSkipMissingButKeepSubtitles() {
        let info = VideoInfo(duration: 84, naturalWidth: 1920, naturalHeight: 1080, frameRate: 30,
                             videoCodec: "avc1", audioCodec: "mp4a", fileSize: 50_541_363)
        let rows = info.rows { _ in "날짜" }
        XCTAssertEqual(rows.map(\.field), [.duration, .resolution, .frameRate, .codec, .size, .subtitles])
        XCTAssertEqual(rows.map(\.value), ["1:24", "1920 × 1080", "30fps", "H.264 / AAC", "48MB", ""])

        let audio = VideoInfo(duration: 84, audioCodec: "mp4a")
        XCTAssertEqual(audio.rows(includesSubtitles: false) { _ in "" }.map(\.field), [.duration, .codec])

        let withSubs = VideoInfo(createdAt: Date(timeIntervalSince1970: 0), subtitleLanguages: ["ko", "en"])
        XCTAssertEqual(withSubs.rows { _ in "그날" }.map(\.value), ["그날", "ko, en"])
    }

    func testChapterAtTime() {
        let info = VideoInfo(chapters: [.init(title: "파일 열기", start: 0), .init(title: "분할 편집", start: 22), .init(title: "저장", start: 65)])
        XCTAssertEqual(info.chapter(at: 0)?.title, "파일 열기")
        XCTAssertEqual(info.chapter(at: 30)?.title, "분할 편집")
        XCTAssertEqual(info.chapter(at: 22)?.title, "분할 편집")
        XCTAssertEqual(info.chapter(at: 90)?.title, "저장")
        XCTAssertNil(VideoInfo().chapter(at: 10))
    }
}
