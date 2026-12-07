import UIKit
import XCTest
@testable import EditoRoom

final class SpikeTests: XCTestCase {
    func testProNeverStartsAds() {
        XCTAssertFalse(AdPolicy.shouldAskConsent(isPro: true))
        XCTAssertFalse(AdPolicy.shouldStartSDK(isPro: true, canRequestAds: true))
        XCTAssertTrue(AdPolicy.shouldStartSDK(isPro: false, canRequestAds: true))
        XCTAssertFalse(AdPolicy.shouldStartSDK(isPro: false, canRequestAds: false))
    }

    func testFontsAreRegistered() {
        for face in FontSpike.faces {
            XCTAssertNotNil(UIFont(name: face, size: 16), face)
        }
    }

    func testTokenFontsAreRegistered() {
        for style in [RoomTextStyle.display, .title, .body, .callout, .caption, .docH1, .docH2, .docBody, .code] {
            XCTAssertNotNil(UIFont(name: style.fontName, size: style.size), style.fontName)
        }
    }

    func testLargeTextIsOverOneMegabyte() {
        XCTAssertGreaterThanOrEqual(LargeText.make().utf8.count, 1_048_576)
    }

    func testInboxCopyDetection() {
        XCTAssertTrue(ScopedFile.isInboxCopy(URL(fileURLWithPath: "/var/mobile/Containers/Data/Application/X/Documents/Inbox/a.md")))
        XCTAssertFalse(ScopedFile.isInboxCopy(URL(fileURLWithPath: "/private/var/mobile/Library/Mobile Documents/com~apple~CloudDocs/a.md")))
    }
}
