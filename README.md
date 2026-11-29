# GMessages

A macOS app that hosts Google Messages for Web (https://messages.google.com/web) in a native window.

It keeps you paired across launches, shows macOS notifications for new messages, shows the unread count on the Dock icon, and opens outside links in your default browser.

## Requirements

- Xcode
- XcodeGen: `brew install xcodegen`

## Build and run

```sh
./scripts/build.sh
open build/Build/Products/Debug/GMessages.app
```

## Pairing

Pair by scanning the QR code shown in the app with Messages on your phone: ⋮ → Device pairing → QR code scanner.

## Known limits

- Notifications depend on the web page using the browser Notification API. If the page doesn't use it, you get no notifications.
- The Dock badge depends on the page title containing the unread count in parentheses. If Google changes the title format, the badge stops updating.
