import EditoRoomCore
import XCTest

final class AdPolicyTests: XCTestCase {
    func testOnlyFreeAsksConsent() {
        XCTAssertTrue(AdPolicy.shouldRequestConsent(pro: .free))
        XCTAssertFalse(AdPolicy.shouldRequestConsent(pro: .pro))
        XCTAssertFalse(AdPolicy.shouldRequestConsent(pro: .unknown))
    }

    func testSDKNeedsFreeAndConsent() {
        XCTAssertTrue(AdPolicy.shouldStartSDK(pro: .free, canRequestAds: true))
        XCTAssertFalse(AdPolicy.shouldStartSDK(pro: .free, canRequestAds: false))
        XCTAssertFalse(AdPolicy.shouldStartSDK(pro: .pro, canRequestAds: true))
        XCTAssertFalse(AdPolicy.shouldStartSDK(pro: .unknown, canRequestAds: true))
    }

    func testBannerHidesWhenPro() {
        XCTAssertTrue(AdPolicy.shouldShowBanner(pro: .free, sdkStarted: true))
        XCTAssertFalse(AdPolicy.shouldShowBanner(pro: .free, sdkStarted: false))
        XCTAssertFalse(AdPolicy.shouldShowBanner(pro: .pro, sdkStarted: true))
        XCTAssertFalse(AdPolicy.shouldShowBanner(pro: .unknown, sdkStarted: true))
    }
}
