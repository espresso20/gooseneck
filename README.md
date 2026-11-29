# Gooseneck

A macOS app that hosts Google Messages for Web (https://messages.google.com/web) in a native window.

It keeps you paired across launches, shows macOS notifications for new messages, shows the unread count on the Dock icon and in the menu bar, and opens outside links in your default browser.

## Requirements

- Xcode
- XcodeGen: `brew install xcodegen`

## Install

```sh
./scripts/install.sh
```

This builds a Release copy and replaces `/Applications/Gooseneck.app`. Launch at login needs the app in /Applications, which is why the script exists. The Release build uses the same bundle ID and data store as the Debug build, so your pairing carries over.

Turn on Launch at Login from the app menu: Gooseneck → Launch at Login.

## Build and run

```sh
./scripts/build.sh
open build/Build/Debug/Gooseneck.app
```

## Pairing

Two ways to pair:

- QR code: View → Pair with QR Code. On the phone, open Messages → ⋮ → Device pairing → QR code scanner.
- Google account: sign in with your **password** and 2FA. Passkeys don't work. WKWebView only supports them in apps Apple grants the web-browser entitlement.

## Notifications

If no banners appear, enable Gooseneck in System Settings → Notifications, then quit and reopen the app.

## Shortcuts

- ⌃⌥M (Control-Option-M) shows or hides Gooseneck from anywhere.

## How it works

Gooseneck is a native window around Google Messages for Web. It bridges the page's notifications to macOS and reads the unread count from the page title. Your phone must be online.

## Known limits

- Notifications depend on the web page using the browser Notification API. If the page doesn't use it, you get no notifications.
- The Dock badge and menu bar count depend on the page title containing the unread count in parentheses. If Google changes the title format, both stop updating.
- Passkeys don't work. Pair with a QR code or your password.
- Launch at Login only works when the app is in /Applications. Use `./scripts/install.sh`.
