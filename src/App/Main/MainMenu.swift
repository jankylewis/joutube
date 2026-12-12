import AppKit

/// The menu bar. Window actions go to the first responder, which reaches `MainWindow`.
enum MainMenu {
    static func build() -> NSMenu {
        let main = NSMenu()
        main.addItem(submenu("Joutube", [
            item("About Joutube", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""),
            .separator(),
            item("Hide Joutube", #selector(NSApplication.hide(_:)), "h"),
            item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            item("Show All", #selector(NSApplication.unhideAllApplications(_:)), ""),
            .separator(),
            item("Quit Joutube", #selector(NSApplication.terminate(_:)), "q"),
        ]))
        main.addItem(submenu("Edit", [
            item("Undo", Selector(("undo:")), "z"),
            item("Redo", Selector(("redo:")), "z", [.command, .shift]),
            .separator(),
            item("Cut", #selector(NSText.cut(_:)), "x"),
            item("Copy", #selector(NSText.copy(_:)), "c"),
            item("Paste", #selector(NSText.paste(_:)), "v"),
            item("Select All", #selector(NSText.selectAll(_:)), "a"),
        ]))
        main.addItem(submenu("View", [
            item("Zoom In", #selector(MainWindow.jtZoomIn(_:)), "="),
            item("Zoom Out", #selector(MainWindow.jtZoomOut(_:)), "-"),
            item("Actual Size", #selector(MainWindow.jtZoomReset(_:)), "0"),
            .separator(),
            item("Clean Player", #selector(MainWindow.jtToggleClean(_:)), "c", [.command, .shift]),
            item("Float on Top", #selector(MainWindow.jtToggleFloat(_:)), "p", [.command, .shift]),
            item("Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]),
        ]))
        main.addItem(submenu("Go", [
            item("Back", #selector(MainWindow.jtBack(_:)), "["),
            item("Forward", #selector(MainWindow.jtForward(_:)), "]"),
            item("Home", #selector(MainWindow.jtHome(_:)), "h", [.command, .shift]),
            item("Reload", #selector(MainWindow.jtReload(_:)), "r"),
            .separator(),
            item("Search", #selector(MainWindow.jtFocusSearch(_:)), "l"),
            item("Open Full Page", #selector(MainWindow.jtFullPage(_:)), "o", [.command, .shift]),
        ]))
        main.addItem(submenu("Tabs", [
            item("New Tab", #selector(MainWindow.jtNewTab(_:)), "t"),
            item("Close Tab", #selector(MainWindow.jtCloseTab(_:)), "w"),
            item("Reopen Closed Tab", #selector(MainWindow.jtReopenTab(_:)), "t", [.command, .shift]),
            .separator(),
            item("Next Tab", #selector(MainWindow.jtNextTab(_:)), "]", [.command, .shift]),
            item("Previous Tab", #selector(MainWindow.jtPreviousTab(_:)), "[", [.command, .shift]),
            item("Next Tab", #selector(MainWindow.jtNextTab(_:)), "\t", [.control]),
            item("Previous Tab", #selector(MainWindow.jtPreviousTab(_:)), "\t", [.control, .shift]),
            .separator(),
        ] + (1...9).map { number in
            let pick = item(number == 9 ? "Last Tab" : "Tab \(number)", #selector(MainWindow.jtSelectTab(_:)), "\(number)")
            pick.tag = number
            return pick
        }))
        let window = submenu("Window", [
            item("Close Window", #selector(NSWindow.performClose(_:)), "w", [.command, .shift]),
            item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("Zoom", #selector(NSWindow.performZoom(_:)), ""),
        ])
        NSApp.windowsMenu = window.submenu
        main.addItem(window)
        return main
    }

    private static func item(_ title: String, _ action: Selector, _ key: String,
                             _ modifiers: NSEvent.ModifierFlags = .command) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        return item
    }

    private static func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let holder = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu(title: title)
        items.forEach(menu.addItem)
        holder.submenu = menu
        return holder
    }
}
