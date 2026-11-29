import AppKit

final class MainWindowController: NSWindowController {
    let webViewController = WebViewController()

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 760),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.contentViewController = webViewController
        window.setContentSize(NSSize(width: 1100, height: 760))
        window.title = "GMessages"
        window.minSize = NSSize(width: 600, height: 400)
        // Closing hides the window; the Dock icon brings it back.
        window.isReleasedWhenClosed = false
        // Centre only on first launch. setFrameAutosaveName restores any saved frame,
        // so it must come after center().
        if UserDefaults.standard.string(forKey: "NSWindow Frame MainWindow") == nil {
            window.center()
        }
        window.setFrameAutosaveName("MainWindow")
        super.init(window: window)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func showMain() {
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
