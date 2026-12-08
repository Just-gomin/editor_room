import Foundation

/// 광고를 언제 준비하고 보여 줄지 정하는 규칙. 광고는 파일 목록 하단 배너 하나뿐이에요.
/// Pro이거나 아직 Pro인지 모르면 동의 화면도, 광고 SDK 시작도, 배너도 없어요.
public enum AdPolicy {
    /// 동의 정보(UMP)를 확인할지
    public static func shouldRequestConsent(pro: ProEntitlement.Status) -> Bool {
        pro == .free
    }

    /// 광고 SDK를 시작할지. 동의 결과가 광고 요청을 허락해야 해요.
    public static func shouldStartSDK(pro: ProEntitlement.Status, canRequestAds: Bool) -> Bool {
        pro == .free && canRequestAds
    }

    /// 배너를 보일지. 구매하는 순간 바로 사라져요.
    public static func shouldShowBanner(pro: ProEntitlement.Status, sdkStarted: Bool) -> Bool {
        pro == .free && sdkStarted
    }
}
