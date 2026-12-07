import XCTest
@testable import EditoRoom

final class SmokeTests: XCTestCase {
    func testTokensExist() {
        XCTAssertEqual(RoomSpace.space4, 16)
    }
}
