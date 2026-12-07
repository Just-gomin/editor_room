import QuartzCore

/// 화면 프레임 간격을 재서 끊김을 알려 줘요. 값은 0.5초마다 한 번만 갱신해요(측정이 화면을 흔들지 않게).
@Observable
final class FrameMeter: NSObject {
    private(set) var worstMs: Double = 0
    private(set) var slowFrames = 0
    private(set) var budgetMs: Double = 16.7

    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var last: CFTimeInterval = 0
    @ObservationIgnored private var recent: [Double] = []
    @ObservationIgnored private var slow = 0
    @ObservationIgnored private var budget: Double = 16.7
    @ObservationIgnored private var ticks = 0

    func start() {
        guard link == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
        last = 0
    }

    func reset() {
        recent = []
        slow = 0
        publish()
    }

    @objc private func tick(_ link: CADisplayLink) {
        defer { last = link.timestamp }
        guard last > 0 else { return }
        let ms = (link.timestamp - last) * 1000
        budget = (link.targetTimestamp - link.timestamp) * 1000
        recent.append(ms)
        if recent.count > 120 { recent.removeFirst() }
        if ms > budget * 1.5 { slow += 1 }
        ticks += 1
        if ticks % 30 == 0 { publish() }
    }

    private func publish() {
        worstMs = recent.max() ?? 0
        slowFrames = slow
        budgetMs = budget
    }
}
