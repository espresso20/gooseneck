#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodegen generate
xcodebuild -project GMessages.xcodeproj -scheme GMessages -configuration Debug \
  -derivedDataPath build build | tail -n 20
echo "Built: build/Build/Products/Debug/GMessages.app"
