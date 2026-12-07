import XCTest
@testable import EditoRoomCore

final class TextCodecTests: XCTestCase {
    func testUTF8WithCRLFRoundTrip() throws {
        let data = Data("첫 줄\r\n둘째 줄\r\n".utf8)
        let decoded = try TextCodec.decode(data)
        XCTAssertEqual(decoded.encoding, .utf8)
        XCTAssertEqual(decoded.lineEnding, .crlf)
        XCTAssertEqual(decoded.text, "첫 줄\n둘째 줄\n")
        XCTAssertEqual(try TextCodec.encode(decoded.text, encoding: decoded.encoding, lineEnding: decoded.lineEnding), data)
    }

    func testBOMIsKept() throws {
        let data = Data([0xEF, 0xBB, 0xBF]) + Data("abc".utf8)
        let decoded = try TextCodec.decode(data)
        XCTAssertEqual(decoded.encoding, .utf8BOM)
        XCTAssertEqual(decoded.text, "abc")
        XCTAssertEqual(try TextCodec.encode(decoded.text, encoding: .utf8BOM, lineEnding: .lf), data)
    }

    func testUTF16LE() throws {
        let data = Data([0xFF, 0xFE]) + "안녕".data(using: .utf16LittleEndian)!
        let decoded = try TextCodec.decode(data)
        XCTAssertEqual(decoded.encoding, .utf16LE)
        XCTAssertEqual(decoded.text, "안녕")
    }

    func testEUCKR() throws {
        let data = "편집실".data(using: TextEncoding.eucKR.stringEncoding)!
        let decoded = try TextCodec.decode(data)
        XCTAssertEqual(decoded.encoding, .eucKR)
        XCTAssertEqual(decoded.text, "편집실")
        XCTAssertEqual(try TextCodec.encode("편집실", encoding: .eucKR, lineEnding: .lf), data)
    }

    func testBinaryIsRejected() {
        XCTAssertThrowsError(try TextCodec.decode(Data([0x50, 0x4B, 0x00, 0x01]))) { error in
            XCTAssertEqual(error as? TextCodecError, .binary)
        }
    }

    func testLineEndingDetection() {
        XCTAssertEqual(TextCodec.detectLineEnding("a\rb"), .cr)
        XCTAssertEqual(TextCodec.detectLineEnding("a\nb\r\n"), .lf)
        XCTAssertEqual(TextCodec.detectLineEnding("한 줄"), .lf)
    }
}
