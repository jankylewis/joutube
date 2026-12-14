import AppKit
import JoutubeCore
import WebKit

/// The one window: the bar, the tab row, and the shown tab's pages. Tabs are saved on every
/// change and restored at launch. Menu actions use `jt` names so a focused web view never takes
/// them for its own `goBack:`.
final class MainWindow: NSWindowController, NSWindowDelegate, NSMenuItemValidation {
    let bar = TopBar()
    let tabBar = TabBar()
    private let content = NSView()
    private let rules: WKContentRuleList?
    private(set) var tabs: [Tab] = []
    private(set) var selected = 0
    private var closed: [URL] = []
    /// Tabs opened in the background since the last switch: the next one goes after them.
    private var backgroundOpened = 0

    var current: Tab { tabs[selected] }

    init(rules: WKContentRuleList?) {
        self.rules = rules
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
        bar.onAction = { [weak self] action in self?.handle(action) }
        tabBar.onSelect = { [weak self] index in self?.select(index) }
        tabBar.onClose = { [weak self] index in self?.closeTab(index) }
        tabBar.onNew = { [weak self] in self?.newTab(Links.home) }
        let titles = Settings.tabTitles
        for (index, text) in Settings.tabs.enumerated() {
            if let url = URL(string: text) { tabs.append(makeTab(url, title: index < titles.count ? titles[index] : nil)) }
        }
        if tabs.isEmpty { tabs.append(makeTab(Links.home)) }
        select(min(max(0, Settings.selectedTab), tabs.count - 1))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    private func layOut(in window: NSWindow) {
        let root = NSView()
        for view in [bar, tabBar, content] {
            view.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(view)
        }
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: root.topAnchor),
            bar.heightAnchor.constraint(equalToConstant: TopBar.height),
            tabBar.topAnchor.constraint(equalTo: bar.bottomAnchor),
            tabBar.heightAnchor.constraint(equalToConstant: TabBar.height),
            content.topAnchor.constraint(equalTo: tabBar.bottomAnchor),
            content.bottomAnchor.constraint(equalTo: root.bottomAnchor),
        ] + [bar, tabBar, content].flatMap { [
            $0.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            $0.trailingAnchor.constraint(equalTo: root.trailingAnchor),
        ] })
        window.contentView = root
    }

    // MARK: Tabs

    private func makeTab(_ url: URL, title: String? = nil) -> Tab {
        let tab = Tab(rules: rules, open: url, title: title)
        tab.onChange = { [weak self] in self?.refresh() }
        tab.onNewTab = { [weak self] url in self?.newTab(url) }
        tab.onBackgroundTab = { [weak self] url in self?.newTab(url, show: false) }
        return tab
    }

    /// A new tab after the shown one. Not shown (`show: false`): the shown tab stays as it is,
    /// and the new one loads when first clicked; several in a row keep the order they were opened.
    func newTab(_ url: URL, show: Bool = true) {
        if show {
            tabs.insert(makeTab(url), at: selected + 1)
            return select(selected + 1)
        }
        backgroundOpened += 1
        tabs.insert(makeTab(url), at: min(selected + backgroundOpened, tabs.count))
        refresh()
    }

    func select(_ index: Int) {
        guard tabs.indices.contains(index) else { return }
        if index != selected, tabs.indices.contains(selected), current.view.superview != nil { current.deactivate() }
        content.subviews.forEach { $0.removeFromSuperview() }
        selected = index
        backgroundOpened = 0
        let tab = current
        tab.view.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(tab.view)
        NSLayoutConstraint.activate([
            tab.view.topAnchor.constraint(equalTo: content.topAnchor),
            tab.view.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            tab.view.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            tab.view.trailingAnchor.constraint(equalTo: content.trailingAnchor),
        ])
        tab.activate()
        window?.makeFirstResponder(tab.activePage)
        refresh()
    }

    func closeTab(_ index: Int) {
        guard tabs.indices.contains(index) else { return }
        let tab = tabs[index]
        if let url = tab.address { closed.append(url) }
        tab.activePage?.evaluateJavaScript("document.querySelectorAll('video').forEach(v => v.pause())")
        tab.view.removeFromSuperview()
        tabs.remove(at: index)
        if tabs.isEmpty { tabs.append(makeTab(Links.home)) }
        if index == selected {
            selected = -1   // the closed tab is gone: nothing to pause
            select(min(index, tabs.count - 1))
        } else {
            if index < selected { selected -= 1 }   // the shown tab keeps playing untouched
            refresh()
        }
    }

    private func refresh() {
        tabBar.show(titles: tabs.map(\.title), selected: selected)
        bar.setPlayerMode(current.inPlayer)
        bar.show(clean: Settings.cleanPlayer, floating: window?.level == .floating)
        window?.title = tabs.indices.contains(selected) ? "\(current.title) - Joutube" : "Joutube"
        let kept = tabs.filter { $0.address != nil }
        Settings.tabs = kept.compactMap { $0.address?.absoluteString }
        Settings.tabTitles = kept.map(\.title)
        Settings.selectedTab = selected
    }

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

    /// A link or words from the search box, `--open`, or anywhere else, in the shown tab.
    func open(_ text: String) {
        if let url = Links.searchTarget(text) { current.open(url) }
    }

    @objc func jtBack(_ sender: Any?) { current.back() }
    @objc func jtForward(_ sender: Any?) { current.forward() }
    @objc func jtReload(_ sender: Any?) { current.activePage?.reload() }
    @objc func jtFocusSearch(_ sender: Any?) { window?.makeFirstResponder(bar.search) }
    @objc func jtHome(_ sender: Any?) { current.open(Links.home) }
    @objc func jtFullPage(_ sender: Any?) { current.openFullPage() }
    @objc func jtNewTab(_ sender: Any?) { newTab(Links.home) }
    @objc func jtCloseTab(_ sender: Any?) { closeTab(selected) }
    @objc func jtNextTab(_ sender: Any?) { select((selected + 1) % tabs.count) }
    @objc func jtPreviousTab(_ sender: Any?) { select((selected + tabs.count - 1) % tabs.count) }

    @objc func jtReopenTab(_ sender: Any?) {
        if let url = closed.popLast() { newTab(url) }
    }

    /// Cmd+1 ... Cmd+8 pick that tab; Cmd+9 the last one (the menu item's tag).
    @objc func jtSelectTab(_ sender: Any?) {
        guard let tag = (sender as? NSMenuItem)?.tag else { return }
        select(tag == 9 ? tabs.count - 1 : tag - 1)
    }

    @objc func jtToggleClean(_ sender: Any?) {
        Settings.cleanPlayer.toggle()
        tabs.forEach { $0.setCleanPlayer(Settings.cleanPlayer) }
        refresh()
    }

    @objc func jtToggleFloat(_ sender: Any?) {
        guard let window else { return }
        window.level = window.level == .floating ? .normal : .floating
        Settings.floating = window.level == .floating
        refresh()
    }

    @objc func jtZoomIn(_ sender: Any?) { setZoom(Settings.zoom + 0.1) }
    @objc func jtZoomOut(_ sender: Any?) { setZoom(Settings.zoom - 0.1) }
    @objc func jtZoomReset(_ sender: Any?) { setZoom(1.0) }

    private func setZoom(_ value: CGFloat) {
        Settings.zoom = min(3.0, max(0.5, (value * 10).rounded() / 10))
        tabs.forEach { $0.setZoom(Settings.zoom) }
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        switch item.action {
        case #selector(jtToggleClean): item.state = Settings.cleanPlayer ? .on : .off
        case #selector(jtToggleFloat): item.state = window?.level == .floating ? .on : .off
        case #selector(jtFullPage): return current.inPlayer
        case #selector(jtForward): return !current.inPlayer && current.browserPage?.canGoForward == true
        case #selector(jtReopenTab): return !closed.isEmpty
        case #selector(jtSelectTab): return item.tag == 9 || item.tag <= tabs.count
        default: break
        }
        return true
    }
}
