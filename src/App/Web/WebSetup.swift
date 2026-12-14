import JoutubeCore
import WebKit

/// What both web views share: the block list, the browser identity, media settings.
enum WebSetup {
    /// Google's sign-in refuses web views that do not say they are Safari.
    static let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 "
        + "(KHTML, like Gecko) Version/18.0 Safari/605.1.15"
    static let handlerName = "joutube"

    /// The compiled block list, from WebKit's cache when this version was compiled before.
    /// `nil` when WebKit refuses it: the app still runs, with the scripts only.
    static func loadRules(_ done: @escaping (WKContentRuleList?) -> Void) {
        let store: WKContentRuleListStore = WKContentRuleListStore.default()
        let id = "joutube-rules-\(Blocking.version)"
        store.lookUpContentRuleList(forIdentifier: id) { cached, _ in
            if let cached {
                done(cached)
                return
            }
            store.compileContentRuleList(forIdentifier: id, encodedContentRuleList: Blocking.rulesJSON) { list, error in
                if let error { NSLog("Joutube: block list refused: \(error)") }
                done(list)
            }
        }
    }

    static func makeView(rules: WKContentRuleList?) -> PageView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()   // keeps the YouTube sign-in between launches
        config.mediaTypesRequiringUserActionForPlayback = []
        config.preferences.isElementFullscreenEnabled = true
        if let rules { config.userContentController.add(rules) }
        let view = PageView(frame: .zero, configuration: config)
        view.customUserAgent = userAgent
        view.allowsBackForwardNavigationGestures = true
        view.underPageBackgroundColor = .black
        view.pageZoom = Settings.zoom
        return view
    }

    static func setScripts(_ view: WKWebView, _ sources: [(String, allFrames: Bool)]) {
        let content = view.configuration.userContentController
        content.removeAllUserScripts()
        for (source, allFrames) in sources {
            content.addUserScript(WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: !allFrames))
        }
    }

    static func listen(_ view: WKWebView, _ target: WKScriptMessageHandler) {
        view.configuration.userContentController.add(WeakHandler(target), name: handlerName)
    }

    /// Presses play from the app, once a second, until the video runs (at most 20 tries). Only
    /// this starts it: WebKit ignores a `play()` from a script inside the page (BUG_001).
    static func pressPlay(_ view: WKWebView) -> Timer {
        var tries = 0
        return Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak view] timer in
            tries += 1
            guard let view, tries <= 20 else { return timer.invalidate() }
            let js = "(v => !v ? 'none' : (!v.paused && v.currentTime > 0) ? 'playing' : (v.play(), 'tried'))"
                + "(document.querySelector('video'))"
            view.evaluateJavaScript(js) { result, _ in
                if result as? String == "playing" { timer.invalidate() }
            }
        }
    }

    static func pauseAll(_ view: WKWebView) {
        view.evaluateJavaScript("document.querySelectorAll('video').forEach(v => v.pause())")
    }
}

/// A web page view whose right-click menu the app may change before it opens.
final class PageView: WKWebView {
    var onMenu: ((NSMenu) -> Void)?
    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        super.willOpenMenu(menu, with: event)
        onMenu?(menu)
    }
}

/// WebKit keeps a strong reference to a message handler; this breaks the cycle with its owner.
final class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}

/// The few choices the app remembers.
enum Settings {
    static let store = UserDefaults.standard
    static var zoom: CGFloat {
        get { CGFloat(store.object(forKey: "zoom") as? Double ?? 1.0) }
        set { store.set(Double(newValue), forKey: "zoom") }
    }
    static var cleanPlayer: Bool {
        get { store.object(forKey: "cleanPlayer") as? Bool ?? true }
        set { store.set(newValue, forKey: "cleanPlayer") }
    }
    /// The open tabs' addresses, and which one is shown, restored at launch.
    static var tabs: [String] {
        get { store.stringArray(forKey: "tabs") ?? [] }
        set { store.set(newValue, forKey: "tabs") }
    }
    static var tabTitles: [String] {
        get { store.stringArray(forKey: "tabTitles") ?? [] }
        set { store.set(newValue, forKey: "tabTitles") }
    }
    static var selectedTab: Int {
        get { store.integer(forKey: "selectedTab") }
        set { store.set(newValue, forKey: "selectedTab") }
    }
    static var floating: Bool {
        get { store.bool(forKey: "floating") }
        set { store.set(newValue, forKey: "floating") }
    }
}
