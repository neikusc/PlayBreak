#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Ad-hoc signing is for local development. See README for Developer ID distribution.
xcodebuild -project PlayBreak.xcodeproj -scheme PlayBreak -configuration Release \
  -derivedDataPath build -destination 'generic/platform=macOS' \
  ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO CODE_SIGN_IDENTITY=- build
mkdir -p dist
# ditto preserves the bundle and extended metadata.
ditto build/Build/Products/Release/PlayBreak.app dist/PlayBreak.app
codesign --verify --deep --strict dist/PlayBreak.app
lipo -info dist/PlayBreak.app/Contents/MacOS/PlayBreak
ditto -c -k --sequesterRsrc --keepParent dist/PlayBreak.app dist/PlayBreak.zip
unzip -t dist/PlayBreak.zip
