import AppKit
import JoutubeCore
import WebKit

/// One tab: its own YouTube pages and its own clean player, in `view`. Nothing loads until the
/// tab is first shown, so restored tabs cost nothing and do not all start playing at once.
/// A tab left for another keeps playing: several videos may play at the same time.
final class Tab {
    let view = NSView()
    /// Title or player state changed: redraw the tab row.
    var onChange: (() -> Void)?
    var onNewTab: ((URL) -> Void)?
    /// A link to open in a new tab that is not shown (right-click, Open in New Tab).
    var onBackgroundTab: ((URL) -> Void)?
    private(set) var inPlayer = false
    private let rules: WKContentRuleList?
    private(set) var browser: Browser?
    private var player: Player?
    private var pending: URL?
    private var watches: [NSKeyValueObservation] = []

    /// The title saved last time, shown until the tab loads.
    private let savedTitle: String?

    init(rules: WKContentRuleList?, open url: URL, title: String? = nil) {
        self.rules = rules
        pending = url
        savedTitle = title
    }

    var loaded: Bool { browser != nil }
    var activePage: WKWebView? { inPlayer ? player?.view : browser?.view }
    var browserPage: WKWebView? { browser?.view }
    var playerPage: WKWebView? { player?.view }
    var playing: URL? { inPlayer ? player?.current : nil }

    /// What to reopen this tab with next launch.
    var address: URL? { pending ?? player?.current.flatMap { inPlayer ? $0 : nil } ?? browser?.view.url }

    var title: String {
        let raw = (activePage?.title).flatMap { $0.isEmpty ? nil : $0 } ?? savedTitle ?? pending.map(Self.guessTitle) ?? "YouTube"
        let trimmed = raw.hasSuffix(" - YouTube") ? String(raw.dropLast(10)) : raw
        return trimmed.isEmpty ? "YouTube" : trimmed
    }

    private static func guessTitle(_ url: URL) -> String {
        Links.videoID(url) != nil ? "Video" : (url.path == "/results" ? "Search" : "YouTube")
    }

    // MARK: Showing and hiding

    func activate() {
        if browser == nil {
            makeBrowser()
            open(pending ?? Links.home)
            pending = nil
        }
    }

    /// Another tab is shown. The video keeps playing as it is; only the app's own play-pressing
    /// stops, so a video the user paused is never started again from a hidden tab (BUG_002).
    func deactivate() {
        player?.stopPressingPlay()
        browser?.stopPressingPlay()
    }

    func setCleanPlayer(_ on: Bool) { browser?.cleanPlayer = on }

    func setZoom(_ zoom: CGFloat) {
        browser?.view.pageZoom = zoom
        player?.view.pageZoom = zoom
    }

    // MARK: Navigation

    /// A link: a video goes to the clean player (when on), anything else to the YouTube pages.
    func open(_ url: URL) {
        if browser == nil { pending = url; return }
        if Settings.cleanPlayer, Links.videoID(url) != nil {
            showPlayer(url)
        } else {
            if inPlayer { closePlayer() }
            browser?.load(url)
        }
    }

    func back() {
        if inPlayer { closePlayer() } else { browser?.view.goBack() }
    }

    func forward() { if !inPlayer { browser?.view.goForward() } }

    func openFullPage() {
        if let url = player?.current { openFullPage(url) }
    }

    func closePlayer() {
        player?.stop()
        setPlayerShown(false)
        if browser?.view.url == nil { browser?.load(Links.home) }   // opened straight to a video
    }

    private func showPlayer(_ url: URL) {
        if player == nil { makePlayer() }
        player?.play(url)
        setPlayerShown(true)
    }

    private func openFullPage(_ url: URL) {
        player?.stop()
        setPlayerShown(false)
        browser?.openFullPage(url)
    }

    private func setPlayerShown(_ shown: Bool) {
        inPlayer = shown
        player?.view.isHidden = !shown
        browser?.view.isHidden = shown
        view.window?.makeFirstResponder(activePage)
        onChange?()
    }

    // MARK: Building

    private func makeBrowser() {
        let made = Browser(rules: rules, cleanPlayer: Settings.cleanPlayer)
        made.onWatch = { [weak self] url in self?.showPlayer(url) }
        made.onNewTab = { [weak self] url in self?.onNewTab?(url) }
        made.onBackgroundTab = { [weak self] url in self?.onBackgroundTab?(url) }
        browser = made
        add(made.view)
    }

    private func makePlayer() {
        let made = Player(rules: rules)
        made.onFullPage = { [weak self] url in self?.openFullPage(url) }
        player = made
        add(made.view)
        made.view.isHidden = true
    }

    /// Sized by frame, not by layout constraints: WebKit moves the page into its own window for
    /// full screen, and a page held by constraints came out with no size there (BUG_003).
    private func add(_ page: WKWebView) {
        page.frame = view.bounds
        page.autoresizingMask = [.width, .height]
        view.addSubview(page)
        watches.append(page.observe(\.title, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async { self?.onChange?() }
        })
    }
}
