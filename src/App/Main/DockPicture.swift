import AppKit

/// The Dock picture without the dark rounded frame. macOS 26 and later put an icon file that is
/// not a full square on a dark frame, but a running app's own picture (`applicationIconImage`)
/// is shown as it is. LazyDock reads the same picture from its pictures folder.
enum DockPicture {
    static func show() {
        guard let url = Bundle.main.url(forResource: "DockPicture", withExtension: "png"),
              let picture = NSImage(contentsOf: url) else { return }
        NSApp.applicationIconImage = picture
        shareWithLazyDock(url)
    }

    /// LazyDock (a Dock replacement) shows `<bundle id>.png` from this folder, when it is
    /// installed. Copied only when it differs, so LazyDock does not redraw at every launch.
    private static func shareWithLazyDock(_ url: URL) {
        let folder = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/LazyDock/Pictures", isDirectory: true)
        guard let id = Bundle.main.bundleIdentifier,
              FileManager.default.fileExists(atPath: folder.path) else { return }
        let target = folder.appendingPathComponent(id + ".png")
        if let new = try? Data(contentsOf: url), (try? Data(contentsOf: target)) != new {
            try? new.write(to: target, options: .atomic)
        }
    }
}
