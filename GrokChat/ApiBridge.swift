import Foundation
import WebKit

/// Bridges network calls from the web UI to native URLSession.
/// The web view cannot call third-party APIs directly because of CORS, so the
/// page posts { id, url, method, headers, body } to the "api" handler and gets
/// raw response chunks back through window.__apiChunk / __apiEnd.
final class ApiBridge: NSObject, WKScriptMessageHandler, WKScriptMessageHandlerWithReply {
    weak var webView: WKWebView?

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        handle(message.body)
    }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        handle(message.body)
        replyHandler(nil, nil)
    }

    private func handle(_ body: Any) {
        guard let dict = body as? [String: Any],
              let id = dict["id"] as? String,
              let urlString = dict["url"] as? String,
              let url = URL(string: urlString) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = (dict["method"] as? String) ?? "POST"
        request.timeoutInterval = 180
        if let headers = dict["headers"] as? [String: String] {
            for (key, value) in headers {
                request.setValue(value, forHTTPHeaderField: key)
            }
        }
        if let text = dict["body"] as? String {
            request.httpBody = text.data(using: .utf8)
            if request.value(forHTTPHeaderField: "Content-Type") == nil {
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            }
        }

        let delegate = StreamDelegate(id: id, webView: webView)
        let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)
        delegate.session = session
        let task = session.dataTask(with: request)
        delegate.task = task
        task.resume()
    }
}

final class StreamDelegate: NSObject, URLSessionDataDelegate {
    private let id: String
    private weak var webView: WKWebView?
    var session: URLSession?
    var task: URLSessionDataTask?

    private var status = 0
    private var errorText = ""
    private var failure: String?

    init(id: String, webView: WKWebView?) {
        self.id = id
        self.webView = webView
    }

    func urlSession(_ session: URLSession,
                    dataTask: URLSessionDataTask,
                    didReceive response: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        status = (response as? HTTPURLResponse)?.statusCode ?? 0
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        if data.isEmpty { return }
        let text = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
        evaluate("window.__apiChunk(\(jsString(id)), \(jsString(text)));")
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error { failure = error.localizedDescription }
        if status >= 400 && failure == nil { failure = "HTTP \(status)" }
        evaluate("window.__apiEnd(\(jsString(id)), \(status), \(jsString(failure ?? "")));")
        session.invalidateAndCancel()
        self.session = nil
        self.task = nil
    }

    private func evaluate(_ javascript: String) {
        DispatchQueue.main.async { [weak self] in
            self?.webView?.evaluateJavaScript(javascript, completionHandler: nil)
        }
    }

    private func jsString(_ value: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [value], options: []),
              var text = String(data: data, encoding: .utf8) else {
            return "\"\""
        }
        text.removeFirst()
        text.removeLast()
        return text
    }
}
