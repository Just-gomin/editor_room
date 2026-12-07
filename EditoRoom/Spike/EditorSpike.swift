import Runestone
import SwiftUI

struct EditorSpike: View {
    @State private var meter = FrameMeter()
    @State private var loadMs: Double?
    @State private var byteCount = 0
    @State private var lineNumbers = true
    @State private var wrap = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: RoomSpace.space1) {
                MetricRow(label: "크기", value: "\(byteCount / 1024)KB", ok: byteCount >= 1_048_576)
                MetricRow(label: "불러오기", value: loadMs.map { String(format: "%.0fms", $0) } ?? "-")
                MetricRow(label: "최근 120프레임 중 최악",
                          value: String(format: "%.1fms / 목표 %.1fms", meter.worstMs, meter.budgetMs),
                          ok: meter.worstMs > 0 ? meter.worstMs <= meter.budgetMs * 1.5 : nil)
                MetricRow(label: "느린 프레임", value: "\(meter.slowFrames)개")
                HStack(spacing: RoomSpace.space2) {
                    Toggle("줄 번호", isOn: $lineNumbers)
                    Toggle("줄바꿈", isOn: $wrap)
                    SpikeButton("측정 초기화") { meter.reset() }
                }
                .roomText(.callout)
                .foregroundStyle(RoomColor.ink)
                Text("빠르게 스크롤하고, 아무 줄에나 한글을 입력해 조합이 끊기지 않는지 봐요.")
                    .roomText(.caption)
                    .foregroundStyle(RoomColor.inkMuted)
            }
            .padding(RoomSpace.space4)
            .background(RoomColor.bgSunken)

            RunestoneEditor(lineNumbers: lineNumbers, wrap: wrap) { ms, bytes in
                loadMs = ms
                byteCount = bytes
            }
        }
        .navigationTitle("3. 편집기")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { meter.start() }
        .onDisappear { meter.stop() }
    }
}

private struct RunestoneEditor: UIViewRepresentable {
    let lineNumbers: Bool
    let wrap: Bool
    let onLoaded: (Double, Int) -> Void

    func makeUIView(context: Context) -> TextView {
        let view = TextView()
        view.backgroundColor = UIColor(RoomColor.bgSurface)
        view.showLineNumbers = lineNumbers
        view.isLineWrappingEnabled = wrap
        view.autocorrectionType = .no
        view.autocapitalizationType = .none
        view.smartQuotesType = .no
        let text = LargeText.make()
        let clock = ContinuousClock()
        let start = clock.now
        view.setState(TextViewState(text: text))
        let elapsed = (clock.now - start).milliseconds
        let bytes = text.utf8.count
        DispatchQueue.main.async { onLoaded(elapsed, bytes) }
        return view
    }

    func updateUIView(_ view: TextView, context: Context) {
        view.showLineNumbers = lineNumbers
        view.isLineWrappingEnabled = wrap
    }
}
