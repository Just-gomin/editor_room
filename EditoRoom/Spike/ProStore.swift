import StoreKit

/// editoroom Pro(비소모성) 구매 상태. StoreKit 2를 써요.
@MainActor
@Observable
final class ProStore {
    static let productID = "app.editoroom.pro"

    private(set) var product: Product?
    private(set) var isPro = false
    private(set) var checked = false
    var message = ""
    @ObservationIgnored private var updates: Task<Void, Never>?

    func start() async {
        if updates == nil {
            updates = Task { [weak self] in
                for await result in Transaction.updates {
                    if case .verified(let transaction) = result { await transaction.finish() }
                    await self?.refresh()
                }
            }
        }
        do {
            product = try await Product.products(for: [Self.productID]).first
            if product == nil { message = "상품을 찾지 못했어요. 스킴의 StoreKit 구성 파일을 확인해 주세요." }
        } catch {
            message = "상품을 불러오지 못했어요: \(error.localizedDescription)"
        }
        await refresh()
    }

    func refresh() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                owned = true
            }
        }
        isPro = owned
        checked = true
    }

    func buy() async {
        guard let product else { return }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    message = "구매했어요. 앱을 다시 켜면 광고 SDK가 시작되지 않아야 해요."
                } else {
                    message = "구매를 확인하지 못했어요."
                }
            case .userCancelled:
                message = "구매를 취소했어요."
            case .pending:
                message = "구매 승인을 기다리고 있어요."
            @unknown default:
                message = "알 수 없는 결과예요."
            }
        } catch {
            message = "구매하지 못했어요: \(error.localizedDescription)"
        }
        await refresh()
    }

    func restore() async {
        do {
            try await AppStore.sync()
            message = isPro ? "복원했어요." : "복원할 구매가 없어요."
        } catch {
            message = "복원하지 못했어요: \(error.localizedDescription)"
        }
        await refresh()
    }
}
