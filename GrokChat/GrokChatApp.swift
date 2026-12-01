import SwiftUI
import WebKit

@main
struct GrokChatApp: App {
    var body: some Scene {
        WindowGroup {
            WebShell()
                .ignoresSafeArea(.all)
                .preferredColorScheme(.dark)
        }
    }
}

struct WebShell: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(context.coordinator.bridge, name: "api")
        let webView = WKWebView(frame: .zero, configuration: config)
        context.coordinator.bridge.webView = webView
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.setKeyboardRequiresUserInteraction(false)

        let url = Bundle.main.url(forResource: "index", withExtension: "html")
            ?? Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web")
        if let url = url {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            webView.loadHTMLString("<h1 style='font-family:-apple-system;color:white;background:#0b0b0d'>Bundle error</h1>", baseURL: nil)
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, WKNavigationDelegate {
        let bridge = ApiBridge()

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.navigationType == .linkActivated,
               let url = navigationAction.request.url,
               let scheme = url.scheme,
               scheme == "http" || scheme == "https" {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}

private extension WKWebView {
    func setKeyboardRequiresUserInteraction(_ value: Bool) {
        let selector = Selector(("_setKeyboardRequiresUserInteraction:"))
        if responds(to: selector), let method = class_getInstanceMethod(WKWebView.self, selector) {
            typealias Fn = @convention(c) (AnyObject, Selector, Bool) -> Void
            let fn = unsafeBitCast(method_getImplementation(method), to: Fn.self)
            fn(self, selector, value)
        }
    }
}
