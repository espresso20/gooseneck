import AppKit
import UserNotifications
import WebKit

// Replaces window.Notification in the page and forwards each notification to macOS.
final class NotificationBridge: NSObject, WKScriptMessageHandler, UNUserNotificationCenterDelegate {
    static let shared = NotificationBridge()

    static let shimSource: String = """
    (function () {
      const post = (title, opts) => {
        try {
          window.webkit.messageHandlers.notify.postMessage({
            title: String(title || ''),
            body: String((opts && opts.body) || ''),
            tag: String((opts && opts.tag) || '')
          });
        } catch (e) {}
      };
      class ShimNotification extends EventTarget {
        constructor(title, opts) {
          super();
          this.title = title; this.body = (opts && opts.body) || ''; this.tag = (opts && opts.tag) || '';
          this.onclick = null; this.onclose = null; this.onerror = null; this.onshow = null;
          post(title, opts);
        }
        close() {}
        static get permission() { return 'granted'; }
        static requestPermission(cb) { if (cb) cb('granted'); return Promise.resolve('granted'); }
      }
      Object.defineProperty(window, 'Notification', { value: ShimNotification, writable: true, configurable: true });
    })();
    """

    func requestAuthorization() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound, .badge]) { _, error in
            if let error {
                NSLog("Notification authorization failed: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        let content = UNMutableNotificationContent()
        content.title = body["title"] as? String ?? ""
        content.body = body["body"] as? String ?? ""
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                NSLog("Failed to post notification: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // No banner while the user is already looking at the app.
        DispatchQueue.main.async {
            let options: UNNotificationPresentationOptions = NSApp.isActive ? [] : [.banner, .sound]
            completionHandler(options)
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        DispatchQueue.main.async {
            (NSApp.delegate as? AppDelegate)?.showMainWindow()
            completionHandler()
        }
    }
}
