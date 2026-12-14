import AppKit
import JoutubeCore
import WebKit

/// YouTube's own pages (home, search, subscriptions, sign-in), locked to YouTube. With the clean
/// player on, a video is never opened here: it goes to `onWatch`.
final class Browser: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    let view: PageView
    var onWatch: ((URL) -> Void)?
    /// A YouTube link to open in a new tab (Cmd+click, or a link that asks for a new window).
    var onNewTab: ((URL) -> Void)?
    /// Right-click, Open in New Tab: a new tab that is not shown, so the video playing goes on.
    var onBackgroundTab: ((URL) -> Void)?
    /// The YouTube link under the pointer at the last right-click, nil when there was none.
    private(set) var contextLink: URL?
    var cleanPlayer: Bool {
        didSet {
            applyScripts()
            view.evaluateJavaScript("window.__joutubeWatch = \(cleanPlayer)")
        }
    }
    /// A video the user asked to see as YouTube's full page; it is not sent to the clean player.
    private var fullPageID: String?
    private var urlWatch: NSKeyValueObservation?
    private var starter: Timer?
    private var startedID: String?

    init(rules: WKContentRuleList?, cleanPlayer: Bool) {
        self.cleanPlayer = cleanPlayer
        view = WebSetup.makeView(rules: rules)
        super.init()
        applyScripts()
        WebSetup.listen(view, self)
        view.navigationDelegate = self
        view.uiDelegate = self
        view.onMenu = { [weak self] menu in self?.editMenu(menu) }
        // YouTube changes pages without loading them (autoplay, keyboard), so watch the address too.
        urlWatch = view.observe(\.url, options: [.new]) { [weak self] web, _ in
            DispatchQueue.main.async { self?.addressChanged(web.url) }
        }
    }

    func load(_ url: URL) { view.load(URLRequest(url: url)) }

    /// Stops pressing play (the tab is being hidden), so a pause is not undone (BUG_002).
    func stopPressingPlay() { starter?.invalidate() }

    func openFullPage(_ url: URL) {
        fullPageID = Links.videoID(url)
        load(url)
    }

    private func applyScripts() {
        WebSetup.setScripts(view, [
            (AdScripts.prune, allFrames: true),
            (AdScripts.skipper, allFrames: false),
            (AdScripts.bridge(watchMode: cleanPlayer), allFrames: false),
        ])
    }

    private func sendsToPlayer(_ url: URL) -> Bool {
        guard cleanPlayer, let id = Links.videoID(url), !Links.isEmbed(url) else { return false }
        return id != fullPageID
    }

    private func addressChanged(_ url: URL?) {
        guard let url else { return }
        if !sendsToPlayer(url) {
            // A full watch page opened: press play once for this video (BUG_001).
            if let id = Links.videoID(url), id != startedID {
                startedID = id
                starter?.invalidate()
                starter = WebSetup.pressPlay(view)
            }
            return
        }
        WebSetup.pauseAll(view)
        if view.canGoBack { view.goBack() } else { load(Links.home) }
        onWatch?(url)
    }

    // MARK: WebKit

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { return decisionHandler(.cancel) }
        let mainFrame = action.targetFrame?.isMainFrame ?? true
        if mainFrame && !Links.opensInside(url) {
            NSWorkspace.shared.open(url)
            return decisionHandler(.cancel)
        }
        if mainFrame && sendsToPlayer(url) {
            onWatch?(url)
            return decisionHandler(.cancel)
        }
        decisionHandler(.allow)
    }

    /// Links that open a new window: YouTube ones in a new tab, others in the default browser.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url {
            if Links.opensInside(url) { onNewTab?(url) } else { NSWorkspace.shared.open(url) }
        }
        return nil
    }

    /// WebKit's "Open Link in New Window" becomes "Open in New Tab", opened in the background.
    func editMenu(_ menu: NSMenu) {
        guard contextLink != nil,
              let index = menu.items.firstIndex(where: { $0.identifier?.rawValue == "WKMenuItemIdentifierOpenLinkInNewWindow" })
        else { return }
        let item = NSMenuItem(title: "Open in New Tab", action: #selector(openContextLinkInNewTab), keyEquivalent: "")
        item.target = self
        menu.removeItem(at: index)
        menu.insertItem(item, at: index)
    }

    @objc func openContextLinkInNewTab() {
        if let contextLink { onBackgroundTab?(contextLink) }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let text = body["url"] as? String else { return }
        if body["kind"] as? String == "contextLink" { contextLink = URL(string: text); return }
        guard let url = URL(string: text) else { return }
        switch body["kind"] as? String {
        case "watch": onWatch?(url)
        case "newTab": onNewTab?(url)
        default: break
        }
    }
}
