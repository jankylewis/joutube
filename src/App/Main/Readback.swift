import AppKit
import WebKit

/// Proof that the app works, from the app itself (see hubs/lessons/LESSON_01):
///   Joutube --readback <file> [--open <link or search>] [--click-first-video]
///           [--cmd-click-first-video] [--right-click-first-video] [--tab <link>]...
///           [--next-tab-at <tick>]... [--fullscreen-at <tick>] [--exit-fullscreen-at <tick>]
/// writes, every 3 s for a minute, what both views show: address, video time, paused, ad state,
/// player errors. A video playing = its time keeps growing between two reports.
enum Readback {
    static let probe = """
    JSON.stringify({
      url: location.href, title: document.title,
      video: (v => v ? { time: v.currentTime, paused: v.paused, muted: v.muted, duration: v.duration } : null)(document.querySelector('video')),
      adShowing: !!document.querySelector('.ad-showing'),
      adCreated: !!document.querySelector('.ad-created'),
      videoLinks: document.querySelectorAll('a#thumbnail[href*="/watch"]').length,
      fullscreen: !!document.fullscreenElement,
      error: (document.querySelector('.ytp-error') || {}).innerText || null,
      adBoxes: document.querySelectorAll('ytd-ad-slot-renderer, ytd-in-feed-ad-layout-renderer').length,
      visibleAdBoxes: [...document.querySelectorAll('ytd-ad-slot-renderer, ytd-in-feed-ad-layout-renderer')].filter(e => e.offsetParent !== null).length
    })
    """
    /// The same first video, clicked with Cmd held: must open in a new tab.
    static let cmdClickFirstVideo = "(a => a && a.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, metaKey: true })))"
        + "(document.querySelector('a#thumbnail[href*=\"/watch\"]'))"
    /// A right-click on the first video: the page tells the app the link (`contextLink`).
    static let rightClickFirstVideo = "(a => a && a.dispatchEvent(new MouseEvent('contextmenu', { bubbles: true, cancelable: true, button: 2 })))"
        + "(document.querySelector('a#thumbnail[href*=\"/watch\"]'))"
    static let fullscreen = "(e => e && e.requestFullscreen())(document.querySelector('#movie_player') || document.querySelector('video'))"
    static let clickFirstVideo = "(document.querySelector('a#thumbnail[href*=\"/watch\"]') || {click(){}}).click()"

    static func start(_ window: MainWindow, arguments: [String]) {
        func value(_ flag: String) -> String? {
            arguments.firstIndex(of: flag).flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }
        }
        if let text = value("--open") { window.open(text) }
        for (index, flag) in arguments.enumerated() where flag == "--tab" && index + 1 < arguments.count {
            if let url = URL(string: arguments[index + 1]) { window.newTab(url) }
        }
        let switches = arguments.enumerated().compactMap { index, flag in
            flag == "--next-tab-at" && index + 1 < arguments.count ? Int(arguments[index + 1]) : nil
        }
        guard let path = value("--readback") else { return }
        let click = arguments.contains("--click-first-video")
        let cmdClick = arguments.contains("--cmd-click-first-video")
        let rightClick = arguments.contains("--right-click-first-video")
        let fullAt = value("--fullscreen-at").flatMap(Int.init), exitAt = value("--exit-fullscreen-at").flatMap(Int.init)
        var tick = 0
        Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { timer in
            tick += 1
            if click && tick == 4 { window.current.browserPage?.evaluateJavaScript(clickFirstVideo) }
            if cmdClick && tick == 4 { window.current.browserPage?.evaluateJavaScript(cmdClickFirstVideo) }
            if rightClick && tick == 4 { window.current.browserPage?.evaluateJavaScript(rightClickFirstVideo) }
            if rightClick && tick == 5 { chooseOpenInNewTab(window) }
            if tick == fullAt { window.current.activePage?.evaluateJavaScript(fullscreen) }
            if tick == exitAt { window.current.activePage?.evaluateJavaScript("document.exitFullscreen()") }
            if switches.contains(tick) { window.jtNextTab(nil) }
            if tick >= 20 { timer.invalidate() }
            report(window) { line in append(line, to: path) }
        }
    }

    /// The menu WebKit would show on a link, edited by the app, then its "Open in New Tab" chosen.
    private static func chooseOpenInNewTab(_ window: MainWindow) {
        guard let browser = window.current.browser else { return }
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Open Link", action: nil, keyEquivalent: ""))
        let webKitItem = NSMenuItem(title: "Open Link in New Window", action: nil, keyEquivalent: "")
        webKitItem.identifier = NSUserInterfaceItemIdentifier("WKMenuItemIdentifierOpenLinkInNewWindow")
        menu.addItem(webKitItem)
        browser.editMenu(menu)
        let titles = menu.items.map(\.title)
        NSLog("Joutube readback: right-click menu \(titles)")
        if let item = menu.items.first(where: { $0.title == "Open in New Tab" }) { menu.performActionForItem(at: menu.index(of: item)) }
    }

    private static func report(_ window: MainWindow, done: @escaping (String) -> Void) {
        let tab = window.current
        let page = tab.activePage
        let size = page.map { "\"\(Int($0.frame.width))x\(Int($0.frame.height))\"" } ?? "null"
        let inOwnWindow = page.map { $0.window !== window.window } ?? false
        read(tab.playerPage) { player in
            read(tab.browserPage) { browser in
                let stamp = ISO8601DateFormatter().string(from: Date())
                let tabs = window.tabs.map { "\"\($0.title.replacingOccurrences(of: "\"", with: "'"))\"" }.joined(separator: ",")
                videos(window.tabs) { all in
                    done("{\"at\":\"\(stamp)\",\"tab\":\(window.selected),\"tabs\":[\(tabs)],\"videos\":[\(all)],"
                        + "\"inPlayer\":\(tab.inPlayer),\"pageSize\":\(size),\"pageInOtherWindow\":\(inOwnWindow),\"player\":\(player),\"browser\":\(browser)}")
                }
            }
        }
    }

    /// Every tab's video: time and paused, or null for a tab not loaded yet.
    private static func videos(_ tabs: [Tab], _ done: @escaping (String) -> Void) {
        var parts: [String] = []
        func next(_ index: Int) {
            guard index < tabs.count, let page = tabs[index].activePage else {
                return index < tabs.count ? (parts.append("null"), next(index + 1)).1 : done(parts.joined(separator: ","))
            }
            page.evaluateJavaScript(
                "JSON.stringify((v => v ? { time: v.currentTime, paused: v.paused } : null)(document.querySelector('video')))"
            ) { result, _ in
                parts.append(result as? String ?? "null")
                next(index + 1)
            }
        }
        next(0)
    }

    private static func read(_ view: WKWebView?, _ done: @escaping (String) -> Void) {
        guard let view else { return done("null") }
        view.evaluateJavaScript(probe) { result, _ in done(result as? String ?? "null") }
    }

    private static func append(_ line: String, to path: String) {
        let data = Data((line + "\n").utf8)
        if let handle = FileHandle(forWritingAtPath: path) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            FileManager.default.createFile(atPath: path, contents: data)
        }
    }
}
