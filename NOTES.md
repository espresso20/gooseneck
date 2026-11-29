# Gooseneck: research notes

Goal: a native macOS app for Google Messages (Pixel/RCS/SMS), closer to iMessage on Mac than a browser tab.

## Constraints
- Google has no public Messages API. Every client either embeds messages.google.com/web or speaks its private protocol.
- The phone stays the source of truth. Messages travel phone -> Google relay -> paired client, encrypted with keys from pairing. If the phone is offline, the Mac gets nothing.
- Pairing options: QR code scanned from the phone, or Google-account pairing (newer).

## Options

### A. Native shell around messages.google.com (WKWebView, Swift)
- Swift/SwiftUI app that hosts the web client in a WKWebView, plus native pieces: Dock badge, UNUserNotification bridge for the web Notification API, menu bar item, global hotkey, launch at login, persistent session.
- Effort: days.
- Risk: Google blocks account sign-in in embedded webviews (`disallowed_useragent`). QR pairing doesn't need Google sign-in, so it should work. Account pairing may need a user-agent override, which can break without warning.
- The UI is still Google's web UI inside a native window.

### B. Native SwiftUI client on the reverse-engineered protocol
- `libgm` from mautrix-gmessages (Go, by tulir, used by Beeper) implements pairing, sync, send, media and RCS features.
- Shape: libgm in a small Go sidecar or a c-archive with a C bridge, SwiftUI UI on top, local SQLite store.
- Effort: weeks.
- Risk: Google changes the protocol and the app breaks until libgm catches up. AGPL-3.0, which is fine for personal use but restricts distribution. Grey area under Google's ToS.

### C. Use an existing app
- Beeper bundles this same bridge. Worth trying first to check whether a polished native UI is what's actually missing.

## Recommendation
Build A first (an MVP in a few days), then decide on B once we know what A lacks. A also settles pairing and notification behaviour, which B needs anyway.

## Open questions
- Is the web UI inside a native window good enough, or is a fully native UI the requirement?
- Personal use only, or distributed? This decides whether AGPL matters.
