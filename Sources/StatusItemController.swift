import AppKit

extension Notification.Name {
    static let gooseneckUnreadCountChanged = Notification.Name("GooseneckUnreadCountChanged")
}

// Menu bar item showing the unread count next to an icon.
final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

    override init() {
        super.init()

        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "bubble.left.and.bubble.right.fill",
                                accessibilityDescription: "Gooseneck")
            image?.isTemplate = true
            button.image = image
            button.imagePosition = .imageLeading
            button.title = ""
        }

        let menu = NSMenu()
        let openItem = menu.addItem(withTitle: "Open Gooseneck",
                                    action: #selector(openGooseneck(_:)),
                                    keyEquivalent: "")
        openItem.target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Gooseneck",
                     action: #selector(NSApplication.terminate(_:)),
                     keyEquivalent: "q")
        statusItem.menu = menu
    }

    func setUnreadCount(_ count: Int) {
        statusItem.button?.title = count > 0 ? " \(count)" : ""
    }

    @objc private func openGooseneck(_ sender: Any?) {
        (NSApp.delegate as? AppDelegate)?.showMainWindow()
    }
}
