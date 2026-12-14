import AppKit
import WebKit

/// Starts the app: menus first, then the window once the block list is ready (cached after the
/// first launch, so this is instant).
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var main: MainWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.build()
        DockPicture.show()
        WebSetup.loadRules { [weak self] rules in
            let window = MainWindow(rules: rules)
            self?.main = window
            // A readback run shows its window but never becomes the active app: the user's keys
            // keep going to the app they are typing in (BUG_002).
            if CommandLine.arguments.contains("--readback") {
                window.window?.orderFrontRegardless()
            } else {
                window.showWindow(nil)
                NSApp.activate(ignoringOtherApps: true)
            }
            Readback.start(window, arguments: CommandLine.arguments)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
