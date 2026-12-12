import AppKit
import JoutubeCore
import WebKit

/// The one window: the bar on top, and below it either the YouTube pages or the clean player.
/// Menu actions use `jt` names so a focused web view never takes them for its own `goBack:`.
final class MainWindow: NSWindowController, NSWindowDelegate, NSMenuItemValidation {
    let browser: Browser
    let player: Player
    let bar = TopBar()
    private var inPlayer = false
    var isPlayerShown: Bool { inPlayer }

    init(rules: WKContentRuleList?) {
        browser = Browser(rules: rules, cleanPlayer: Settings.cleanPlayer)
        player = Player(rules: rules)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 820),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "Joutube"
        window.minSize = NSSize(width: 560, height: 360)
        window.backgroundColor = Pixel.bar
        super.init(window: window)
        window.delegate = self
        layOut(in: window)
        window.center()
        window.setFrameAutosaveName("JoutubeMain")
        window.level = Settings.floating ? .floating : .normal
        browser.onWatch = { [weak self] url in self?.showPlayer(url) }
        player.onFullPage = { [weak self] url in self?.openFullPage(url) }
        bar.onAction = { [weak self] action in self?.handle(action) }
        refreshBar()
        browser.load(Links.home)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    private func layOut(in window: NSWindow) {
        let root = NSView()
        for view in [bar, browser.view, player.view] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(view)
        }
        var constraints = [
            bar.topAnchor.constraint(equalTo: root.topAnchor),
            bar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            bar.heightAnchor.constraint(equalToConstant: TopBar.height),
        ]
        for page in [browser.view, player.view] {
            constraints += [
                page.topAnchor.constraint(equalTo: bar.bottomAnchor),
                page.leadingAnchor.constraint(equalTo: root.leadingAnchor),
                page.trailingAnchor.constraint(equalTo: root.trailingAnchor),
                page.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            ]
        }
        NSLayoutConstraint.activate(constraints)
        player.view.isHidden = true
        window.contentView = root
    }

    private var activePage: WKWebView { inPlayer ? player.view : browser.view }

    // MARK: Player

    func showPlayer(_ url: URL) {
        player.play(url)
        setPlayerShown(true)
    }

    func closePlayer() {
        player.stop()
        setPlayerShown(false)
    }

    func openFullPage(_ url: URL) {
        closePlayer()
        browser.openFullPage(url)
    }

    private func setPlayerShown(_ shown: Bool) {
        inPlayer = shown
        player.view.isHidden = !shown
        browser.view.isHidden = shown
        bar.setPlayerMode(shown)
        window?.makeFirstResponder(activePage)
    }

    private func refreshBar() { bar.show(clean: browser.cleanPlayer, floating: window?.level == .floating) }

    // MARK: Actions (bar and menus)

    private func handle(_ action: TopBar.Action) {
        switch action {
        case .back: jtBack(nil)
        case .forward: jtForward(nil)
        case .home: jtHome(nil)
        case .reload: jtReload(nil)
        case .fullPage: jtFullPage(nil)
        case .toggleClean: jtToggleClean(nil)
        case .toggleFloat: jtToggleFloat(nil)
        case .search(let text): open(text)
        }
    }

    /// A link or words from the search box, `--open`, or anywhere else.
    func open(_ text: String) {
        guard let url = Links.searchTarget(text) else { return }
        if browser.cleanPlayer, Links.videoID(url) != nil {
            showPlayer(url)
        } else {
            if inPlayer { closePlayer() }
            browser.load(url)
        }
    }

    @objc func jtBack(_ sender: Any?) {
        if inPlayer { closePlayer() } else { browser.view.goBack() }
    }
    @objc func jtForward(_ sender: Any?) { if !inPlayer { browser.view.goForward() } }
    @objc func jtReload(_ sender: Any?) { activePage.reload() }
    @objc func jtFocusSearch(_ sender: Any?) { window?.makeFirstResponder(bar.search) }

    @objc func jtHome(_ sender: Any?) {
        if inPlayer { closePlayer() }
        browser.load(Links.home)
    }

    @objc func jtFullPage(_ sender: Any?) {
        if let url = player.current { openFullPage(url) }
    }

    @objc func jtToggleClean(_ sender: Any?) {
        browser.cleanPlayer.toggle()
        Settings.cleanPlayer = browser.cleanPlayer
        refreshBar()
    }

    @objc func jtToggleFloat(_ sender: Any?) {
        guard let window else { return }
        window.level = window.level == .floating ? .normal : .floating
        Settings.floating = window.level == .floating
        refreshBar()
    }

    @objc func jtZoomIn(_ sender: Any?) { setZoom(Settings.zoom + 0.1) }
    @objc func jtZoomOut(_ sender: Any?) { setZoom(Settings.zoom - 0.1) }
    @objc func jtZoomReset(_ sender: Any?) { setZoom(1.0) }

    private func setZoom(_ value: CGFloat) {
        let zoom = min(3.0, max(0.5, (value * 10).rounded() / 10))
        Settings.zoom = zoom
        browser.view.pageZoom = zoom
        player.view.pageZoom = zoom
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        switch item.action {
        case #selector(jtToggleClean): item.state = browser.cleanPlayer ? .on : .off
        case #selector(jtToggleFloat): item.state = window?.level == .floating ? .on : .off
        case #selector(jtFullPage): return inPlayer
        case #selector(jtForward): return !inPlayer && browser.view.canGoForward
        default: break
        }
        return true
    }
}
