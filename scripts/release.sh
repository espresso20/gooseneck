#!/usr/bin/env bash
# Builds a universal Release app, signs it with Developer ID, notarizes it,
# staples the ticket and zips it for a GitHub release.
#
# One-time setup:
#   1. Xcode → Settings → Accounts → Manage Certificates → + → Developer ID Application
#   2. xcrun notarytool store-credentials gooseneck-notary --apple-id <you> --team-id <TEAMID>
#      (prompts for an app-specific password from appleid.apple.com)
#
# Usage: scripts/release.sh <version>      e.g. scripts/release.sh 0.1.1
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:?usage: scripts/release.sh <version>}"
PROFILE="${NOTARY_PROFILE:-gooseneck-notary}"
DERIVED=build/release
APP="$DERIVED/Build/Products/Release/Gooseneck.app"
ZIP="build/dist/Gooseneck-$VERSION-macOS.zip"

IDENTITY_LINE=$(security find-identity -v -p codesigning | grep "Developer ID Application" | head -1 || true)
if [[ -z "$IDENTITY_LINE" ]]; then
  echo "No 'Developer ID Application' certificate found. See the setup notes at the top of this script." >&2
  exit 1
fi
IDENTITY=$(sed -E 's/.*"(.*)"/\1/' <<<"$IDENTITY_LINE")
TEAM=$(sed -E 's/.*\(([A-Z0-9]+)\)"$/\1/' <<<"$IDENTITY_LINE")
echo "Signing as: $IDENTITY (team $TEAM)"

xcodegen generate >/dev/null
rm -rf "$DERIVED"
xcodebuild -project Gooseneck.xcodeproj -scheme Gooseneck -configuration Release \
  -derivedDataPath "$DERIVED" -destination 'generic/platform=macOS' \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  MARKETING_VERSION="$VERSION" \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="$IDENTITY" DEVELOPMENT_TEAM="$TEAM" \
  ENABLE_HARDENED_RUNTIME=YES OTHER_CODE_SIGN_FLAGS="--timestamp" \
  CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
  -quiet build

echo "Verifying signature"
codesign --verify --deep --strict --verbose=2 "$APP"
if codesign -d --entitlements - "$APP" 2>/dev/null | grep -q get-task-allow; then
  echo "App still has the get-task-allow entitlement; Apple will reject it" >&2; exit 1
fi
codesign -dv "$APP" 2>&1 | grep -E "Authority=Developer ID|flags=.*runtime" >/dev/null \
  || { echo "App is missing Developer ID signature or hardened runtime" >&2; exit 1; }

mkdir -p build/dist
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

echo "Submitting to Apple notary service (usually a few minutes)"
NOTARY_OUT=$(xcrun notarytool submit "$ZIP" --keychain-profile "$PROFILE" --wait 2>&1 | tee /dev/stderr)
if ! grep -q "status: Accepted" <<<"$NOTARY_OUT"; then
  SUB_ID=$(grep -m1 -E "^\s*id:" <<<"$NOTARY_OUT" | awk '{print $2}')
  echo "Notarization was not accepted. Log:" >&2
  xcrun notarytool log "$SUB_ID" --keychain-profile "$PROFILE" >&2 || true
  exit 1
fi

echo "Stapling ticket"
xcrun stapler staple "$APP"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

echo "Gatekeeper check"
spctl --assess --type execute --verbose=2 "$APP"

echo
echo "Ready: $ZIP"
shasum -a 256 "$ZIP"
