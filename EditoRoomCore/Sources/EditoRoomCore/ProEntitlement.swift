import Foundation

/// editoroom Pro(광고 제거, 비소모성) 구매 상태를 정하는 규칙.
/// StoreKit은 앱 타깃에서 쓰고, 여기서는 거래 목록만 보고 판단해요.
public enum ProEntitlement {
    public static let productID = "app.editoroom.pro"

    /// 앱이 아는 Pro 상태. 확인 전(`unknown`)에는 광고도 구매 권유도 띄우지 않아요.
    public enum Status: String, Sendable, Equatable {
        case unknown, free, pro

        public var isPro: Bool { self == .pro }
    }

    /// 거래 하나에서 판단에 필요한 것만 담아요.
    public struct Ownership: Sendable, Equatable {
        public var productID: String
        public var revocationDate: Date?

        public init(productID: String, revocationDate: Date? = nil) {
            self.productID = productID
            self.revocationDate = revocationDate
        }
    }

    /// 현재 소유 목록에 환불되지 않은 Pro가 있으면 Pro예요.
    public static func status(from owned: [Ownership]) -> Status {
        owned.contains { $0.productID == productID && $0.revocationDate == nil } ? .pro : .free
    }

    /// 지난번에 저장해 둔 값으로 시작 상태를 정해요. 저장된 값이 없거나 깨졌으면 확인 전이에요.
    public static func cachedStatus(_ raw: String?) -> Status {
        raw.flatMap(Status.init(rawValue:)) ?? .unknown
    }
}
