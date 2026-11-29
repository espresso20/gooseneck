#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodegen generate
xcodebuild -project Gooseneck.xcodeproj -scheme Gooseneck -configuration Debug \
  -derivedDataPath build build | tail -n 20
echo "Built: build/Build/Products/Debug/Gooseneck.app"
