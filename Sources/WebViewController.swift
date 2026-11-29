import AppKit
import WebKit

// Google rejects default WKWebView user agents, so present as desktop Safari.
private let safariUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"

final class WebViewController: NSViewController, WKNavigationDelegate, WKUIDelegate {
    // Sign-in hops through youtube.com (cookie sync) and regional google.<tld> hosts, so those stay in the app.
    private static let allowedDomains = ["google.com", "gstatic.com", "googleusercontent.com", "googleapis.com", "youtube.com"]
    private static let regionalGoogleRegex = try? NSRegularExpression(pattern: #"(^|\.)google\.[a-z]{2,3}(\.[a-z]{2})?$"#)
    private static let startURL = URL(string: "https://messages.google.com/web/conversations")!

    private static let unreadRegex = try? NSRegularExpression(pattern: #"\((\d+)\)"#)

    private let webView: WKWebView
    private var titleObservation: NSKeyValueObservation?

    init() {
        let configuration = WKWebViewConfiguration()
        // Default store is persistent, which keeps the pairing across launches.
        configuration.websiteDataStore = .default()
        let shim = WKUserScript(source: NotificationBridge.shimSource,
                                injectionTime: .atDocumentStart,
                                forMainFrameOnly: true)
        configuration.userContentController.addUserScript(shim)
        configuration.userContentController.add(NotificationBridge.shared, name: "notify")
        configuration.userContentController.add(NotificationBridge.shared, name: "log")
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init(nibName: nil, bundle: nil)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.customUserAgent = safariUserAgent
        webView.allowsBackForwardNavigationGestures = false
        // Lets Safari's Develop menu attach to the page for debugging.
        webView.isInspectable = true
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(appDidBecomeActive),
                           name: NSApplication.didBecomeActiveNotification, object: nil)
        center.addObserver(self, selector: #selector(appDidResignActive),
                           name: NSApplication.didResignActiveNotification, object: nil)
        titleObservation = webView.observe(\.title, options: [.new]) { [weak self] webView, _ in
            self?.updateBadge(for: webView.title)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func loadView() {
        view = webView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        webView.load(URLRequest(url: Self.startURL))
    }

    @objc private func appDidBecomeActive() { setPageActive(true) }
    @objc private func appDidResignActive() { setPageActive(false) }

    private func setPageActive(_ active: Bool) {
        webView.evaluateJavaScript("window.__gooseneckSetActive && window.__gooseneckSetActive(\(active))")
    }

    func reload() {
        webView.reload()
    }

    // Google Messages' sign-in page (redirects to the conversations list when already paired).
    func showPairing() {
        webView.load(URLRequest(url: URL(string: "https://messages.google.com/web/authentication")!))
    }

    // Page titles like "Messages (3)" carry the unread count. Best effort: depends on the page.
    private func updateBadge(for title: String?) {
        var count = 0
        if let title, let regex = Self.unreadRegex,
           let match = regex.firstMatch(in: title, range: NSRange(title.startIndex..., in: title)),
           let range = Range(match.range(at: 1), in: title),
           let parsed = Int(title[range]) {
            count = parsed
        }
        NSApp.dockTile.badgeLabel = count > 0 ? String(count) : nil
        NotificationCenter.default.post(name: .gooseneckUnreadCountChanged, object: nil,
                                        userInfo: ["count": count])
        view.window?.title = "Gooseneck"
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel)
            return
        }
        // Frames inside the page (sign-in helpers, embeds) never go to the browser.
        if let target = navigationAction.targetFrame, !target.isMainFrame {
            decisionHandler(.allow)
            return
        }
        if Self.isAllowed(url) {
            decisionHandler(.allow)
        } else {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
        }
    }

    static func isAllowed(_ url: URL) -> Bool {
        let scheme = url.scheme ?? ""
        if scheme == "blob" || scheme == "data" || url.absoluteString == "about:blank" {
            return true
        }
        let host = url.host ?? ""
        if allowedDomains.contains(where: { host == $0 || host.hasSuffix("." + $0) }) {
            return true
        }
        guard let regex = regionalGoogleRegex else { return false }
        return regex.firstMatch(in: host, range: NSRange(host.startIndex..., in: host)) != nil
    }

    // MARK: - WKUIDelegate

    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            NSWorkspace.shared.open(url)
        }
        return nil
    }

    func webView(_ webView: WKWebView,
                 runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        if let window = webView.window {
            panel.beginSheetModal(for: window) { response in
                completionHandler(response == .OK ? panel.urls : nil)
            }
        } else {
            panel.begin { response in
                completionHandler(response == .OK ? panel.urls : nil)
            }
        }
    }
}
