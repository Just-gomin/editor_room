import AppTrackingTransparency
import GoogleMobileAds
import SwiftUI
import UserMessagingPlatform

/// 광고 SDK를 시작할지 정하는 규칙. Pro면 동의 화면도, SDK 초기화도 하지 않아요.
enum AdPolicy {
    static func shouldAskConsent(isPro: Bool) -> Bool { !isPro }
    static func shouldStartSDK(isPro: Bool, canRequestAds: Bool) -> Bool { !isPro && canRequestAds }
}

@MainActor
@Observable
final class AdsController {
    /// Google 테스트 배너 광고 단위
    static let testBannerUnitID = "ca-app-pub-3940256099942544/2435281174"

    private(set) var sdkStarted = false
    private(set) var status = "아직 판단 전이에요."

    func startIfAllowed(isPro: Bool) async {
        guard AdPolicy.shouldAskConsent(isPro: isPro) else {
            status = "Pro라서 동의 화면과 광고 SDK를 시작하지 않았어요."
            return
        }
        do {
            try await ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters())
            if let root = Self.rootViewController() {
                try await ConsentForm.loadAndPresentIfRequired(from: root)
            }
        } catch {
            status = "동의 정보를 받지 못했어요: \(error.localizedDescription)"
        }
        guard AdPolicy.shouldStartSDK(isPro: isPro, canRequestAds: ConsentInformation.shared.canRequestAds) else {
            status = "동의가 없어 광고 SDK를 시작하지 않았어요."
            return
        }
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        _ = await MobileAds.shared.start()
        sdkStarted = true
        status = "광고 SDK를 시작했어요."
    }

    static func rootViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first
    }
}

struct TestBanner: UIViewRepresentable {
    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = AdsController.testBannerUnitID
        banner.rootViewController = AdsController.rootViewController()
        banner.load(Request())
        return banner
    }

    func updateUIView(_ view: BannerView, context: Context) {}
}
