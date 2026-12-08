import EditoRoomCore
import StoreKitTest
import XCTest
@testable import EditoRoom

/// 저장소 루트의 StoreKit 구성 파일로 구매·환불·복원을 시험해요.
@MainActor
final class ProStoreTests: XCTestCase {
    private var session: SKTestSession!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        let config = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("EditoRoom.storekit")
        session = try SKTestSession(contentsOf: config)
        session.disableDialogs = true
        session.clearTransactions()
        defaults = UserDefaults(suiteName: "ProStoreTests")
        defaults.removePersistentDomain(forName: "ProStoreTests")
    }

    override func tearDown() async throws {
        session.clearTransactions()
        defaults.removePersistentDomain(forName: "ProStoreTests")
    }

    func testStartsUnknownThenFree() async {
        let store = ProStore(defaults: defaults)
        XCTAssertEqual(store.status, .unknown)
        await store.refresh()
        XCTAssertEqual(store.status, .free)
    }

    func testLoadsProduct() async {
        let store = ProStore(defaults: defaults)
        await store.loadProduct()
        XCTAssertEqual(store.product?.id, ProEntitlement.productID)
        XCTAssertFalse(store.productFailed)
    }

    func testPurchaseMakesPro() async throws {
        let store = ProStore(defaults: defaults)
        let products = try await Product.products(for: [ProEntitlement.productID])
        let product = try XCTUnwrap(products.first)
        let result = try await product.purchase()
        await store.handle(.success(result))
        XCTAssertEqual(store.status, .pro)
        XCTAssertNotNil(store.notice)
    }

    func testRefundRemovesPro() async throws {
        let store = ProStore(defaults: defaults)
        let transaction = try await session.buyProduct(identifier: ProEntitlement.productID)
        await store.refresh()
        XCTAssertEqual(store.status, .pro)

        try session.refundTransaction(identifier: UInt(transaction.id))
        await store.refresh()
        XCTAssertEqual(store.status, .free)
    }

    func testStatusIsRememberedForNextLaunch() async throws {
        _ = try await session.buyProduct(identifier: ProEntitlement.productID)
        await ProStore(defaults: defaults).refresh()
        XCTAssertEqual(ProStore(defaults: defaults).status, .pro)
    }

    func testCancelledPurchaseShowsNothing() async {
        let store = ProStore(defaults: defaults)
        await store.handle(.success(.userCancelled))
        XCTAssertNil(store.notice)
    }
}
