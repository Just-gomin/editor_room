import EditoRoomCore
import StoreKit

/// editoroom Pro(광고 제거, 비소모성) 구매·복원. StoreKit 2를 써요.
@MainActor
@Observable
final class ProStore {
    /// 지금 Pro인지. 앱을 켜면 지난번 값으로 시작해서 광고가 잠깐 보였다 사라지지 않게 해요.
    private(set) var status: ProEntitlement.Status
    private(set) var isWorking = false
    /// 구매 화면에 보일 상품. 불러오기 전에는 nil이에요.
    private(set) var product: Product?
    /// 상품을 불러오지 못했어요(오프라인, 스토어 오류).
    private(set) var productFailed = false
    /// 구매·복원 결과를 알릴 문구
    var notice: String?

    var isPro: Bool { status.isPro }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var updates: Task<Void, Never>?
    private static let statusKey = "proStatus"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        status = ProEntitlement.cachedStatus(defaults.string(forKey: Self.statusKey))
    }

    /// 다른 기기 구매, 환불, 가족 공유 같은 바깥 변화를 듣고, 지금 상태를 확인해요.
    func start() async {
        if updates == nil {
            updates = Task { [weak self] in
                for await result in Transaction.updates {
                    if case .verified(let transaction) = result { await transaction.finish() }
                    await self?.refresh()
                }
            }
        }
        await refresh()
    }

    func refresh() async {
        var owned: [ProEntitlement.Ownership] = []
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                owned.append(.init(productID: transaction.productID, revocationDate: transaction.revocationDate))
            }
        }
        set(ProEntitlement.status(from: owned))
    }

    func loadProduct() async {
        guard product == nil else { return }
        productFailed = false
        do {
            product = try await Product.products(for: [ProEntitlement.productID]).first
        } catch {
            product = nil
        }
        productFailed = product == nil
    }

    /// 구매 버튼(시스템 `ProductView`)이 돌려준 결과를 처리해요.
    func handle(_ result: Result<Product.PurchaseResult, Error>) async {
        switch result {
        case .success(.success(let verification)):
            if case .verified(let transaction) = verification {
                await transaction.finish()
                await refresh()
                notice = String(localized: "광고를 없앴어요. 고마워요!")
            } else {
                notice = String(localized: "구매를 확인하지 못했어요. 잠시 뒤 '구매 복원'을 눌러 주세요.")
            }
        case .success(.pending):
            notice = String(localized: "구매 승인을 기다리고 있어요. 승인되면 광고가 사라져요.")
        case .success(.userCancelled):
            break
        case .success:
            break
        case .failure(let error):
            notice = String(localized: "구매하지 못했어요: \(error.localizedDescription)")
        }
    }

    /// 같은 Apple 계정으로 산 Pro를 되찾아요.
    func restore() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await AppStore.sync()
            await refresh()
            notice = isPro ? String(localized: "구매를 복원했어요.") : String(localized: "복원할 구매가 없어요.")
        } catch StoreKitError.userCancelled {
            return
        } catch {
            notice = String(localized: "복원하지 못했어요: \(error.localizedDescription)")
        }
    }

    private func set(_ newStatus: ProEntitlement.Status) {
        status = newStatus
        defaults.set(newStatus.rawValue, forKey: Self.statusKey)
    }
}
