import SwiftUI
import UIKit

/// 두 손가락 확대·축소와 두 번 탭 확대를 지원하는 사진 뷰
struct ZoomableImage: UIViewRepresentable {
    let image: UIImage
    /// 90도 회전 횟수(보기만 돌리고 파일은 그대로)
    var quarterTurns = 0
    /// 화면에 맞춘 크기를 100으로 본 배율
    var onZoom: (Int) -> Void = { _ in }

    func makeUIView(context: Context) -> ZoomScrollView {
        let view = ZoomScrollView()
        view.onZoom = onZoom
        view.display(image, quarterTurns: quarterTurns)
        return view
    }

    func updateUIView(_ view: ZoomScrollView, context: Context) {
        view.onZoom = onZoom
        // 같은 사진·같은 방향이면 다시 그리지 않아요(배율 보고 → 다시 그리기가 반복되지 않게).
        if view.source !== image || view.quarterTurns != quarterTurns {
            view.display(image, quarterTurns: quarterTurns)
        }
    }
}

final class ZoomScrollView: UIScrollView, UIScrollViewDelegate {
    let imageView = UIImageView()
    private(set) weak var source: UIImage?
    private(set) var quarterTurns = 0
    var onZoom: (Int) -> Void = { _ in }
    private var lastReported: Int?
    private var lastBounds: CGSize = .zero
    private var fitScale: CGFloat = 1

    override init(frame: CGRect) {
        super.init(frame: frame)
        delegate = self
        showsVerticalScrollIndicator = false
        showsHorizontalScrollIndicator = false
        decelerationRate = .fast
        contentInsetAdjustmentBehavior = .never
        backgroundColor = .clear
        addSubview(imageView)
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)
        isAccessibilityElement = true
        accessibilityTraits = .image
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func display(_ image: UIImage, quarterTurns: Int) {
        source = image
        self.quarterTurns = quarterTurns
        let shown = image.rotated(quarterTurns: quarterTurns)
        zoomScale = 1
        imageView.image = shown
        imageView.frame = CGRect(origin: .zero, size: shown.size)
        contentSize = shown.size
        lastBounds = .zero
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if bounds.size != lastBounds, bounds.width > 0 {
            lastBounds = bounds.size
            configureScales()
        }
        center()
    }

    private func configureScales() {
        guard let size = imageView.image?.size, size.width > 0, size.height > 0 else { return }
        fitScale = min(bounds.width / size.width, bounds.height / size.height)
        minimumZoomScale = fitScale
        maximumZoomScale = max(fitScale * 8, 2)
        zoomScale = fitScale
        report()
    }

    private func center() {
        let offsetX = max(0, (bounds.width - contentSize.width) / 2)
        let offsetY = max(0, (bounds.height - contentSize.height) / 2)
        imageView.center = CGPoint(x: contentSize.width / 2 + offsetX, y: contentSize.height / 2 + offsetY)
    }

    private func report() {
        let value = Int((zoomScale / max(fitScale, 0.0001) * 100).rounded())
        guard value != lastReported else { return }
        lastReported = value
        let onZoom = onZoom
        // 화면 갱신 중에 SwiftUI 상태를 바꾸지 않게 다음 차례로 미뤄요.
        DispatchQueue.main.async { onZoom(value) }
    }

    @objc private func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        if zoomScale > fitScale * 1.01 {
            setZoomScale(fitScale, animated: true)
        } else {
            let target = min(maximumZoomScale, fitScale * 2.5)
            let point = gesture.location(in: imageView)
            let size = CGSize(width: bounds.width / target, height: bounds.height / target)
            zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), animated: true)
        }
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        center()
        report()
    }
}
