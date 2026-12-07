import SwiftUI
import WebKit

/// HTML 문자열을 WKWebView로 보여 줘요. 스크립트는 기본으로 꺼요.
struct HTMLPreview: UIViewRepresentable {
    let html: String
    var allowScripts = false
    /// 그리기가 끝나면 불러요. 두 번째 값은 'script-probe' 요소의 글자예요(스크립트 차단 확인용).
    var onRendered: (Date, String?) -> Void = { _, _ in }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = allowScripts
        let view = WKWebView(frame: .zero, configuration: config)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.navigationDelegate = context.coordinator
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.onRendered = onRendered
        guard context.coordinator.loadedHTML != html else { return }
        context.coordinator.loadedHTML = html
        view.loadHTMLString(html, baseURL: nil)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var loadedHTML: String?
        var onRendered: (Date, String?) -> Void = { _, _ in }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            // 미리보기 안에서 다른 페이지로 넘어가지 않게 막아요.
            let scheme = action.request.url?.scheme ?? "about"
            decisionHandler(scheme == "about" ? .allow : .cancel)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            let finished = Date()
            // 앱이 직접 실행하는 JS는 페이지 스크립트 설정과 상관없이 돌아요.
            webView.evaluateJavaScript("document.getElementById('script-probe')?.textContent") { value, _ in
                self.onRendered(finished, value as? String)
            }
        }
    }
}
