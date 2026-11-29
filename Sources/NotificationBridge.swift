import AppKit
import UserNotifications
import WebKit
import os

private let logger = Logger(subsystem: "io.github.espresso20.gooseneck", category: "notify")

// Shims the page's notification, permission and visibility APIs and forwards notifications to macOS.
final class NotificationBridge: NSObject, WKScriptMessageHandler, UNUserNotificationCenterDelegate {
    static let shared = NotificationBridge()

    static let shimSource: String = """
    (function () {
      const handlers = window.webkit && window.webkit.messageHandlers;
      const send = (name, msg) => { try { handlers[name].postMessage(msg); } catch (e) {} };
      const log = (m) => send('log', String(m));
      const post = (title, opts, source) => {
        log('notification via ' + source);
        send('notify', {
          title: String(title || ''),
          body: String((opts && opts.body) || ''),
          tag: String((opts && opts.tag) || '')
        });
      };

      // Page-level Notification API.
      class ShimNotification extends EventTarget {
        constructor(title, opts) {
          super();
          this.title = title; this.body = (opts && opts.body) || ''; this.tag = (opts && opts.tag) || '';
          this.onclick = null; this.onclose = null; this.onerror = null; this.onshow = null;
          post(title, opts, 'constructor');
        }
        close() {}
        static get permission() { return 'granted'; }
        static requestPermission(cb) { if (cb) cb('granted'); return Promise.resolve('granted'); }
      }
      Object.defineProperty(window, 'Notification', { value: ShimNotification, writable: true, configurable: true });

      // Service worker notifications called from the page.
      if (window.ServiceWorkerRegistration) {
        ServiceWorkerRegistration.prototype.showNotification = function (title, opts) {
          post(title, opts, 'serviceWorker');
          return Promise.resolve();
        };
        ServiceWorkerRegistration.prototype.getNotifications = function () { return Promise.resolve([]); };
      }

      // Permissions API reports notifications as granted.
      if (navigator.permissions && navigator.permissions.query) {
        const query = navigator.permissions.query.bind(navigator.permissions);
        navigator.permissions.query = function (desc) {
          if (desc && (desc.name === 'notifications' || desc.name === 'push')) {
            log('permissions.query ' + desc.name);
            return Promise.resolve({ name: desc.name, state: 'granted', onchange: null,
                                     addEventListener() {}, removeEventListener() {} });
          }
          return query(desc);
        };
      }

      // Page visibility follows the app's active state, so the page knows when to notify.
      let active = true;
      const docProto = Document.prototype;
      Object.defineProperty(docProto, 'visibilityState', { configurable: true, get() { return active ? 'visible' : 'hidden'; } });
      Object.defineProperty(docProto, 'hidden', { configurable: true, get() { return !active; } });
      const hasFocus = docProto.hasFocus;
      docProto.hasFocus = function () { return active && hasFocus.call(this); };
      window.__gooseneckSetActive = function (isActive) {
        if (isActive === active) return;
        active = isActive;
        log('active=' + isActive);
        document.dispatchEvent(new Event('visibilitychange'));
        window.dispatchEvent(new Event(isActive ? 'focus' : 'blur'));
      };

      log('shim installed');
    })();
    """

    func requestAuthorization() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error {
                logger.error("Notification authorization failed: \(error.localizedDescription, privacy: .public)")
            }
            center.getNotificationSettings { settings in
                logger.info("Notification authorization granted=\(granted, privacy: .public) status=\(settings.authorizationStatus.rawValue, privacy: .public) alertStyle=\(settings.alertStyle.rawValue, privacy: .public)")
            }
        }
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        if message.name == "log" {
            logger.info("page: \(String(describing: message.body), privacy: .public)")
            return
        }
        guard let body = message.body as? [String: Any] else { return }
        let content = UNMutableNotificationContent()
        content.title = body["title"] as? String ?? ""
        content.body = body["body"] as? String ?? ""
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                logger.error("Failed to post notification: \(error.localizedDescription, privacy: .public)")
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
