import SwiftUI

struct StoreSpike: View {
    @Environment(ProStore.self) private var pro
    @Environment(AdsController.self) private var ads

    var body: some View {
        SpikeScreen("6. 결제·광고", note: "Xcode에서 실행하면 StoreKit 구성 파일로 결제를 시험해요. 구매한 뒤 앱을 완전히 종료하고 다시 켜서 '광고 SDK'가 시작되지 않았는지 봐요. 구매 기록은 Xcode의 Debug → StoreKit → Manage Transactions에서 지워요.") {
            MetricRow(label: "상품", value: pro.product.map { "\($0.displayName) · \($0.displayPrice)" } ?? "-")
            MetricRow(label: "Pro", value: pro.checked ? (pro.isPro ? "있음" : "없음") : "확인 중")
            MetricRow(label: "이번 실행의 광고 SDK", value: ads.sdkStarted ? "시작함" : "시작 안 함",
                      ok: pro.checked && pro.isPro ? !ads.sdkStarted : nil)
            SpikeMessage(text: ads.status)
            HStack(spacing: RoomSpace.space2) {
                SpikeButton("구매") { Task { await pro.buy() } }
                    .disabled(pro.product == nil || pro.isPro)
                SpikeButton("복원") { Task { await pro.restore() } }
            }
            SpikeMessage(text: pro.message)
            if ads.sdkStarted && !pro.isPro {
                TestBanner()
                    .frame(width: 320, height: 50)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}
