import AppKit
import Carbon.HIToolbox
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    private var windowController: MainWindowController?
    private var statusItemController: StatusItemController?
    private var hotKey: HotKey?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = buildMainMenu()
        let controller = MainWindowController()
        windowController = controller
        controller.showMain()
        NotificationBridge.shared.requestAuthorization()
        let statusItem = StatusItemController()
        statusItemController = statusItem
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(unreadCountChanged(_:)),
                                               name: .gooseneckUnreadCountChanged,
                                               object: nil)
        hotKey = HotKey(keyCode: UInt32(kVK_ANSI_M),
                        modifiers: UInt32(controlKey | optionKey)) { [weak self] in
            self?.toggleFromHotKey()
        }
    }

    // Shows Gooseneck if it is hidden or behind, hides it if it is frontmost and visible.
    private func toggleFromHotKey() {
        if NSApp.isActive, windowController?.window?.isVisible == true {
            NSApp.hide(nil)
        } else {
            showMainWindow()
        }
    }

    @objc private func unreadCountChanged(_ notification: Notification) {
        let count = notification.userInfo?["count"] as? Int ?? 0
        statusItemController?.setUnreadCount(count)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            showMainWindow()
        }
        return true
    }

    func showMainWindow() {
        windowController?.showMain()
    }

    @objc func reloadPage(_ sender: Any?) {
        windowController?.webViewController.reload()
    }

    @objc func showPairingCode(_ sender: Any?) {
        showMainWindow()
        windowController?.webViewController.showPairing()
    }

    @objc func toggleLaunchAtLogin(_ sender: Any?) {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Could not change Launch at Login"
            alert.informativeText = error.localizedDescription
            alert.alertStyle = .warning
            alert.runModal()
        }
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(toggleLaunchAtLogin(_:)) {
            menuItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        }
        return true
    }

    // MARK: - Main menu

    private func buildMainMenu() -> NSMenu {
        let mainMenu = NSMenu()

        // App menu
        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Gooseneck",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
                        keyEquivalent: "")
        let launchItem = appMenu.addItem(withTitle: "Launch at Login",
                                         action: #selector(toggleLaunchAtLogin(_:)),
                                         keyEquivalent: "")
        launchItem.target = self
        // The separator below also closes this group; no second one added.
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Gooseneck",
                        action: #selector(NSApplication.hide(_:)),
                        keyEquivalent: "h")
        let hideOthers = appMenu.addItem(withTitle: "Hide Others",
                                         action: #selector(NSApplication.hideOtherApplications(_:)),
                                         keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All",
                        action: #selector(NSApplication.unhideAllApplications(_:)),
                        keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Gooseneck",
                        action: #selector(NSApplication.terminate(_:)),
                        keyEquivalent: "q")
        appItem.submenu = appMenu

        // Edit menu. Nil target, so the responder chain reaches the web view.
        let editItem = NSMenuItem()
        mainMenu.addItem(editItem)
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo",
                         action: #selector(UndoManager.undo),
                         keyEquivalent: "z")
        let redo = editMenu.addItem(withTitle: "Redo",
                                    action: #selector(UndoManager.redo),
                                    keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu

        // View menu
        let viewItem = NSMenuItem()
        mainMenu.addItem(viewItem)
        let viewMenu = NSMenu(title: "View")
        let reload = viewMenu.addItem(withTitle: "Reload",
                                      action: #selector(reloadPage(_:)),
                                      keyEquivalent: "r")
        reload.target = self
        let pair = viewMenu.addItem(withTitle: "Pair with QR Code",
                                    action: #selector(showPairingCode(_:)),
                                    keyEquivalent: "")
        pair.target = self
        viewItem.submenu = viewMenu

        // Window menu
        let windowItem = NSMenuItem()
        mainMenu.addItem(windowItem)
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize",
                           action: #selector(NSWindow.performMiniaturize(_:)),
                           keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Close",
                           action: #selector(NSWindow.performClose(_:)),
                           keyEquivalent: "w")
        windowMenu.addItem(withTitle: "Zoom",
                           action: #selector(NSWindow.performZoom(_:)),
                           keyEquivalent: "")
        windowItem.submenu = windowMenu
        NSApp.windowsMenu = windowMenu

        return mainMenu
    }
}
