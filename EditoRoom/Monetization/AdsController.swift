import EditoRoomCore
import GoogleMobileAds
import SwiftUI
import UserMessagingPlatform

/// 광고 동의(UMP)와 광고 SDK 시작. 추적 허용(ATT) 팝업은 띄우지 않고 비맞춤 광고만 요청해요.
@MainActor
@Observable
final class AdsController {
    /// 광고 SDK가 시작돼 배너를 요청할 수 있어요.
    private(set) var sdkStarted = false
    /// 설정에 '개인정보 옵션'을 보여야 하는지(EEA·영국 등에서 동의를 바꿀 수 있게)
    private(set) var privacyOptionsRequired = false

    /// 배너 광고 단위. 빌드 설정 ADMOB_BANNER_ID에서 와요(DEBUG는 Google 테스트 단위).
    let bannerUnitID = Bundle.main.object(forInfoDictionaryKey: "EditoRoomBannerUnitID") as? String ?? ""

    @ObservationIgnored private var isPreparing = false

    /// Pro 상태가 정해질 때마다 불러요. 무료일 때만 동의를 확인하고 SDK를 시작해요.
    func prepare(pro: ProEntitlement.Status) async {
        guard AdPolicy.shouldRequestConsent(pro: pro), !sdkStarted, !isPreparing else { return }
        isPreparing = true
        defer { isPreparing = false }

        let consent = ConsentInformation.shared
        do {
            try await consent.requestConsentInfoUpdate(with: RequestParameters())
            try await ConsentForm.loadAndPresentIfRequired(from: Self.topViewController())
        } catch {
            // 동의 정보를 못 받아도 앱은 그대로 써요. 지난번 동의가 있으면 그걸로 판단해요.
            print("광고 동의 확인 실패: \(error.localizedDescription)")
        }
        privacyOptionsRequired = consent.privacyOptionsRequirementStatus == .required

        guard AdPolicy.shouldStartSDK(pro: pro, canRequestAds: consent.canRequestAds) else { return }
        _ = await MobileAds.shared.start()
        sdkStarted = true
    }

    /// 설정의 '개인정보 옵션': 동의를 다시 고르거나 철회해요.
    func presentPrivacyOptions() async {
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: Self.topViewController())
        } catch {
            print("개인정보 옵션을 열지 못함: \(error.localizedDescription)")
        }
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    /// 비맞춤 광고 요청
    static func request() -> Request {
        let request = Request()
        let extras = Extras()
        extras.additionalParameters = ["npa": "1"]
        request.register(extras)
        return request
    }

    /// 지금 맨 위에 떠 있는 화면(설정 시트 위에서도 동의 화면을 띄울 수 있게)
    static func topViewController() -> UIViewController? {
        let root = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first
        var top = root
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}
