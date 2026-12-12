import AppKit
import JoutubeCore
import WebKit

/// The clean player: YouTube's embedded player (the one other websites use), full window.
/// It shows few or no ads. When a video refuses to play here, `onFullPage` opens YouTube's page.
final class Player: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    let view: WKWebView
    var onFullPage: ((URL) -> Void)?
    /// The watch address of the video playing, for "Open Full Page".
    private(set) var current: URL?
    private var starter: Timer?

    init(rules: WKContentRuleList?) {
        view = WebSetup.makeView(rules: rules)
        super.init()
        WebSetup.setScripts(view, [
            (AdScripts.prune, allFrames: true),
            (AdScripts.skipper, allFrames: false),
            (AdScripts.player, allFrames: false),
        ])
        WebSetup.listen(view, self)
        view.navigationDelegate = self
        view.uiDelegate = self
    }

    func play(_ watch: URL) {
        guard let id = Links.videoID(watch) else { return }
        let start = Links.startSeconds(watch)
        current = Links.watchURL(id: id, start: start)
        var request = URLRequest(url: Links.embedURL(id: id, start: start, list: Links.playlistID(watch)))
        request.setValue(Links.embedReferrer, forHTTPHeaderField: "Referer")
        view.load(request)
        starter?.invalidate()
        starter = WebSetup.pressPlay(view)
    }

    /// Stops pressing play (the tab is being hidden), so a pause is not undone (BUG_002).
    func stopPressingPlay() { starter?.invalidate() }

    func stop() {
        starter?.invalidate()
        WebSetup.pauseAll(view)
        view.loadHTMLString("<html style='background:#000'></html>", baseURL: nil)
        current = nil
    }

    // MARK: WebKit

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { return decisionHandler(.cancel) }
        let mainFrame = action.targetFrame?.isMainFrame ?? true
        if !mainFrame || Links.isEmbed(url) || url.scheme == "about" { return decisionHandler(.allow) }
        decisionHandler(.cancel)
        open(url)
    }

    /// The player's own links (title, end screen, "Watch on YouTube") ask for a new window.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url { open(url) }
        return nil
    }

    /// Another video plays here too; a channel or other YouTube page opens in the browser view.
    private func open(_ url: URL) {
        if Links.videoID(url) != nil, Links.videoID(url) != current.flatMap(Links.videoID) {
            play(url)
        } else if Links.opensInside(url) {
            onFullPage?(url)
        } else {
            NSWorkspace.shared.open(url)
        }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], body["kind"] as? String == "embedError",
              let current else { return }
        NSLog("Joutube: clean player refused (\(body["text"] as? String ?? "")); opening the full page")
        onFullPage?(current)
    }
}
