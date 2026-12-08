import EditoRoomCore
import GoogleMobileAds
import SwiftUI

/// 파일 목록 하단의 광고 자리: 배너 하나와 '광고 제거' 버튼. 배너는 화면 너비 그대로 펼쳐요(앵커 적응형 배너).
/// AdMob 배치 정책(버튼 바로 옆 배너 금지)에 따라 배너 위아래에 여백을 둬서 잘못 누르는 일을 줄여요.
/// Pro이거나 광고 SDK가 시작되지 않았거나 광고를 받지 못하면 아무것도 그리지 않아요.
struct AdBanner: View {
    @Environment(ProStore.self) private var pro
    @Environment(AdsController.self) private var ads

    @State private var width: CGFloat = 0
    @State private var failed = false
    @State private var isShowingPro = false
    #if DEBUG
    @AppStorage("debug.hideAds") private var debugHideAds = false
    #endif

    private var isVisible: Bool {
        #if DEBUG
        if debugHideAds { return false }
        #endif
        return AdPolicy.shouldShowBanner(pro: pro.status, sdkStarted: ads.sdkStarted) && !failed
    }

    var body: some View {
        VStack(spacing: 0) {
            if isVisible {
                VStack(spacing: 0) {
                    HStack {
                        Text("광고").roomText(.caption).foregroundStyle(RoomColor.inkMuted)
                        Spacer()
                        Button("광고 제거") { isShowingPro = true }
                            .roomText(.caption)
                            .foregroundStyle(RoomColor.primaryStrong)
                            .frame(minHeight: 44)
                    }
                    .padding(.horizontal, RoomSpace.space4)
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
                    if width > 0 {
                        Spacer().frame(height: RoomSpace.space2)
                        let size = currentOrientationAnchoredAdaptiveBanner(width: width)
                        BannerAdView(unitID: ads.bannerUnitID, size: size) { failed = !$0 }
                            .frame(width: min(size.size.width, width), height: size.size.height)
                            .clipped()
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.bottom, RoomSpace.space6)
            }
        }
        .frame(maxWidth: .infinity)
        .sheet(isPresented: $isShowingPro) {
            NavigationStack {
                ProView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("완료") { isShowingPro = false }
                        }
                    }
            }
        }
    }
}

/// Google 배너(`BannerView`)를 SwiftUI로 감싸요.
private struct BannerAdView: UIViewRepresentable {
    let unitID: String
    let size: AdSize
    let onResult: (Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onResult: onResult) }

    func makeUIView(context: Context) -> BannerView {
        // 처음부터 광고 크기로 만들어요.
        let banner = BannerView(frame: CGRect(origin: .zero, size: size.size))
        banner.adSize = size
        banner.adUnitID = unitID
        banner.delegate = context.coordinator
        banner.rootViewController = AdsController.topViewController()
        banner.load(AdsController.request())
        return banner
    }

    /// UIKit 배너가 자기 크기를 고집하지 않고 SwiftUI가 준 크기를 따르게 해요.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: BannerView, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? size.size.width, height: proposal.height ?? size.size.height)
    }

    func updateUIView(_ banner: BannerView, context: Context) {
        context.coordinator.onResult = onResult
        if !isAdSizeEqualToSize(size1: banner.adSize, size2: size) {
            banner.adSize = size
        }
    }

    final class Coordinator: NSObject, BannerViewDelegate {
        var onResult: (Bool) -> Void

        init(onResult: @escaping (Bool) -> Void) { self.onResult = onResult }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) { onResult(true) }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            print("배너 광고를 받지 못함: \(error.localizedDescription)")
            onResult(false)
        }
    }
}
