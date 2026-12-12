import AppKit
import WebKit

/// Proof that the app works, from the app itself (see hubs/lessons/LESSON_01):
///   Joutube --readback <file> [--open <link or search>] [--click-first-video]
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
      error: (document.querySelector('.ytp-error') || {}).innerText || null,
      adBoxes: document.querySelectorAll('ytd-ad-slot-renderer, ytd-in-feed-ad-layout-renderer').length,
      visibleAdBoxes: [...document.querySelectorAll('ytd-ad-slot-renderer, ytd-in-feed-ad-layout-renderer')].filter(e => e.offsetParent !== null).length
    })
    """
    static let clickFirstVideo = "(document.querySelector('a#thumbnail[href*=\"/watch\"]') || {click(){}}).click()"

    static func start(_ window: MainWindow, arguments: [String]) {
        func value(_ flag: String) -> String? {
            arguments.firstIndex(of: flag).flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }
        }
        if let text = value("--open") { window.open(text) }
        guard let path = value("--readback") else { return }
        let click = arguments.contains("--click-first-video")
        var tick = 0
        Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { timer in
            tick += 1
            if click && tick == 4 { window.browser.view.evaluateJavaScript(clickFirstVideo) }
            if tick >= 20 { timer.invalidate() }
            report(window) { line in append(line, to: path) }
        }
    }

    private static func report(_ window: MainWindow, done: @escaping (String) -> Void) {
        read(window.player.view) { player in
            read(window.browser.view) { browser in
                let stamp = ISO8601DateFormatter().string(from: Date())
                done("{\"at\":\"\(stamp)\",\"inPlayer\":\(window.isPlayerShown),\"player\":\(player),\"browser\":\(browser)}")
            }
        }
    }

    private static func read(_ view: WKWebView, _ done: @escaping (String) -> Void) {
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
