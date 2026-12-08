import EditoRoomCore
import StoreKitTest
import XCTest
@testable import EditoRoom

/// 테스트 번들에 든 StoreKit 구성 파일(EditoRoom.storekit)로 구매·환불·복원을 시험해요.
@MainActor
final class ProStoreTests: XCTestCase {
    private var session: SKTestSession!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "EditoRoom")
        session.disableDialogs = true
        session.clearTransactions()
        defaults = UserDefaults(suiteName: "ProStoreTests")
        defaults.removePersistentDomain(forName: "ProStoreTests")
    }

    /// 화면 없는 CI 시뮬레이터에서는 StoreKit 시험 환경이 늦게 뜨거나 상품을 내주지 않기도 해요.
    /// 잠시 기다려도 상품이 없으면 그 테스트는 건너뛰어요(Pro 판단 규칙은 EditoRoomCore 테스트가 지켜요).
    private func requireProducts() async throws {
        for _ in 0..<10 {
            if let products = try? await Product.products(for: [ProEntitlement.productID]), !products.isEmpty {
                return
            }
            try await Task.sleep(for: .seconds(1))
        }
        throw XCTSkip("StoreKit 시험 환경이 상품을 내주지 않아요. Xcode에서 직접 실행해 확인해 주세요.")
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

    func testLoadsProduct() async throws {
        try await requireProducts()
        let store = ProStore(defaults: defaults)
        await store.loadProduct()
        XCTAssertEqual(store.product?.id, ProEntitlement.productID)
        XCTAssertFalse(store.productFailed)
    }

    func testPurchaseMakesPro() async throws {
        try await requireProducts()
        let store = ProStore(defaults: defaults)
        let products = try await Product.products(for: [ProEntitlement.productID])
        let product = try XCTUnwrap(products.first)
        let result = try await product.purchase()
        await store.handle(.success(result))
        XCTAssertEqual(store.status, .pro)
        XCTAssertNotNil(store.notice)
    }

    func testRefundRemovesPro() async throws {
        try await requireProducts()
        let store = ProStore(defaults: defaults)
        let transaction = try await session.buyProduct(identifier: ProEntitlement.productID)
        await store.refresh()
        XCTAssertEqual(store.status, .pro)

        try session.refundTransaction(identifier: UInt(transaction.id))
        await store.refresh()
        XCTAssertEqual(store.status, .free)
    }

    func testStatusIsRememberedForNextLaunch() async throws {
        try await requireProducts()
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
