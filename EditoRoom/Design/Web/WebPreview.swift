import SwiftUI
import UIKit
import WebKit

/// 미리보기에 명령을 보내요(목차 이동, 글자 크기, 찾기).
@MainActor
final class WebPreviewController: FindBarPresenting {
    fileprivate weak var webView: WKWebView?
    private var findsAfterLoading = false

    var isFindBarVisible: Bool { webView?.findInteraction?.isFindNavigatorVisible ?? false }

    func scroll(toAnchor anchor: String) {
        let safe = anchor.filter { $0.isLetter || $0.isNumber || $0 == "-" }
        webView?.evaluateJavaScript("document.getElementById('\(safe)')?.scrollIntoView({behavior:'smooth'})")
    }

    func setFontSize(_ size: Int) {
        webView?.evaluateJavaScript("document.documentElement.style.setProperty('--size','\(size)px')")
    }

    /// 문서를 읽는 중에 띄우면 읽기가 끝날 때 찾기 막대가 사라져서, 다 읽은 다음에 띄워요.
    func find() {
        guard let webView else { return }
        guard !webView.isLoading else {
            findsAfterLoading = true
            return
        }
        webView.becomeFirstResponder()
        webView.findInteraction?.presentFindNavigator(showingReplace: false)
    }

    fileprivate func didFinishLoading() {
        guard findsAfterLoading else { return }
        findsAfterLoading = false
        find()
    }
}

/// HTML을 WKWebView로 보여 줘요. 페이지의 스크립트는 항상 꺼요.
/// 다시 그려도 스크롤 위치를 지켜서, 편집하면서 미리보기를 볼 수 있어요.
struct WebPreview: UIViewRepresentable {
    let html: String
    /// 상대 경로 이미지·CSS를 읽을 폴더
    var folder: URL?
    var controller: WebPreviewController?
    /// 사용자 HTML은 브라우저처럼 그려요: 불투명한 흰 캔버스, 페이지가 `color-scheme`을 밝히면 그걸 따라요.
    /// 우리 CSS로 감싼 마크다운은 앱 배경 위에 투명하게 그려요.
    var rendersLikeBrowser = false
    /// 시스템 찾기 막대가 화면 맨 아래를 덮고 있어요. 찾은 글자를 막대 위로 올려요.
    var isFinding = false

    /// 키보드 없이 떠 있는 찾기 막대가 화면 끝에서부터 덮는 높이(여백 포함)
    private static let findBarHeight: CGFloat = 72

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        config.setURLSchemeHandler(context.coordinator.schemeHandler, forURLScheme: RoomSchemeHandler.scheme)
        config.dataDetectorTypes = []
        let view = WKWebView(frame: .zero, configuration: config)
        if rendersLikeBrowser {
            // 웹 기본 캔버스색(흰색)이에요. 앱 색이 아니라서 토큰을 쓰지 않아요.
            view.isOpaque = true
            view.backgroundColor = .white
            view.scrollView.backgroundColor = .white
        } else {
            view.isOpaque = false
            view.backgroundColor = UIColor(RoomColor.bgApp)
            view.scrollView.backgroundColor = UIColor(RoomColor.bgApp)
        }
        view.isFindInteractionEnabled = true
        view.navigationDelegate = context.coordinator
        view.allowsLinkPreview = false
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        controller?.webView = view
        let covered = isFinding ? Self.findBarHeight : 0
        if #available(iOS 26, *) {
            if view.obscuredContentInsets.bottom != covered { view.obscuredContentInsets.bottom = covered }
        } else if view.scrollView.contentInset.bottom != covered {
            view.scrollView.contentInset.bottom = covered
        }
        let coordinator = context.coordinator
        coordinator.controller = controller
        coordinator.schemeHandler.allowedRoot = folder
        guard coordinator.loadedHTML != html else { return }
        coordinator.loadedHTML = html
        coordinator.pendingScroll = coordinator.hasLoaded ? view.scrollView.contentOffset : nil
        view.loadHTMLString(html, baseURL: RoomSchemeHandler.baseURL(for: folder))
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        let schemeHandler = RoomSchemeHandler()
        weak var controller: WebPreviewController?
        var loadedHTML: String?
        var hasLoaded = false
        var pendingScroll: CGPoint?

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard let url = action.request.url else { return .cancel }
            if action.navigationType == .linkActivated {
                // 같은 문서 안의 #목차 이동만 허용하고, 바깥 링크는 Safari 등 다른 앱으로 열어요.
                if url.fragment != nil, url.scheme == RoomSchemeHandler.scheme || url.scheme == "about" {
                    return .allow
                }
                if ["http", "https", "mailto"].contains(url.scheme ?? "") {
                    await UIApplication.shared.open(url)
                }
                return .cancel
            }
            return ["about", RoomSchemeHandler.scheme].contains(url.scheme ?? "") ? .allow : .cancel
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            hasLoaded = true
            if let offset = pendingScroll {
                pendingScroll = nil
                let y = Int(offset.y)
                webView.evaluateJavaScript("window.scrollTo(0, \(y))")
            }
            controller?.didFinishLoading()
        }
    }
}

#Preview("미리보기 · 라이트") {
    WebPreview(html: DocumentStyle.page(body: "<h1>제목</h1><p>본문과 <a href='https://example.com'>링크</a></p><pre><code><span class='tok-keyword'>let</span> a = 1</code></pre>", fontSize: 16))
}

#Preview("미리보기 · 다크") {
    WebPreview(html: DocumentStyle.page(body: "<h1>제목</h1><p>본문</p>", fontSize: 16))
        .preferredColorScheme(.dark)
}
