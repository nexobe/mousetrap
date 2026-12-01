#!/bin/zsh
# Builds MouseTrap.app in this folder.
set -e
cd "$(dirname "$0")"
BUNDLE_ID="${BUNDLE_ID:-local.mousetrap}"
VERSION="${VERSION:-1.0.0}"
APP=MouseTrap.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp icon/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
TMP=$(mktemp -d)
# Universal binary: Apple Silicon + Intel, macOS 12 and later.
for ARCH in arm64 x86_64; do
  swiftc -O -swift-version 5 -target "$ARCH-apple-macos12" main.swift \
    -o "$TMP/MouseTrap-$ARCH" -framework Cocoa -framework Carbon
done
lipo -create "$TMP/MouseTrap-arm64" "$TMP/MouseTrap-x86_64" -output "$APP/Contents/MacOS/MouseTrap"
rm -rf "$TMP"
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>MouseTrap</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleExecutable</key><string>MouseTrap</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSUIElement</key><true/>
  <key>LSMinimumSystemVersion</key><string>12.0</string>
</dict>
</plist>
EOF
codesign --force --sign - "$APP" >/dev/null 2>&1 || true
echo "Built $PWD/$APP"
