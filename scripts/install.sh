#!/usr/bin/env bash
# Builds a Release Gooseneck.app and replaces the copy in /Applications.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "Generating Xcode project"
xcodegen generate

echo "Building Release"
xcodebuild -project Gooseneck.xcodeproj -scheme Gooseneck -configuration Release \
  -derivedDataPath build -quiet build

echo "Quitting Gooseneck if it is running"
osascript -e 'quit app "Gooseneck"' >/dev/null 2>&1 || true
for _ in 1 2 3 4 5; do pgrep -x Gooseneck >/dev/null || break; sleep 1; done
pkill -x Gooseneck 2>/dev/null || true
sleep 1

echo "Replacing /Applications/Gooseneck.app"
rm -rf /Applications/Gooseneck.app
cp -R build/Build/Products/Release/Gooseneck.app /Applications/

echo "Opening /Applications/Gooseneck.app"
open /Applications/Gooseneck.app
echo "Installed /Applications/Gooseneck.app"
