import EditoRoomCore
import Foundation
import XCTest

final class ProEntitlementTests: XCTestCase {
    private let pro = ProEntitlement.productID

    func testEmptyIsFree() {
        XCTAssertEqual(ProEntitlement.status(from: []), .free)
    }

    func testPurchasedIsPro() {
        XCTAssertEqual(ProEntitlement.status(from: [.init(productID: pro)]), .pro)
    }

    func testRefundedIsFree() {
        let refunded = ProEntitlement.Ownership(productID: pro, revocationDate: Date())
        XCTAssertEqual(ProEntitlement.status(from: [refunded]), .free)
    }

    func testOtherProductIsFree() {
        XCTAssertEqual(ProEntitlement.status(from: [.init(productID: "app.editoroom.other")]), .free)
    }

    func testRefundedAndRepurchasedIsPro() {
        let owned: [ProEntitlement.Ownership] = [
            .init(productID: pro, revocationDate: Date()),
            .init(productID: pro),
        ]
        XCTAssertEqual(ProEntitlement.status(from: owned), .pro)
    }

    func testCachedStatus() {
        XCTAssertEqual(ProEntitlement.cachedStatus(nil), .unknown)
        XCTAssertEqual(ProEntitlement.cachedStatus("pro"), .pro)
        XCTAssertEqual(ProEntitlement.cachedStatus("free"), .free)
        XCTAssertEqual(ProEntitlement.cachedStatus("broken"), .unknown)
        XCTAssertTrue(ProEntitlement.Status.pro.isPro)
        XCTAssertFalse(ProEntitlement.Status.unknown.isPro)
    }
}
