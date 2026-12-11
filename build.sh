#!/bin/zsh
# Builds "Pomo Oppo.app" in ./build as a universal app (Apple Silicon + Intel).
# Usage: ./build.sh            build the app
#        ./build.sh --install  also copy it to /Applications
#        ./build.sh --zip      also make build/PomoOppo-<version>.zip for a GitHub release
set -e
cd "$(dirname "$0")"
VERSION="1.10.0"
BUILD_NUMBER="16"

swift build -c release --triple arm64-apple-macosx13.0
swift build -c release --triple x86_64-apple-macosx13.0

APP="build/Pomo Oppo.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create .build/arm64-apple-macosx/release/PomoOppo .build/x86_64-apple-macosx/release/PomoOppo \
  -output "$APP/Contents/MacOS/PomoOppo"

# App icon, drawn by the app itself.
HOST_BIN=".build/$(uname -m)-apple-macosx/release/PomoOppo"
rm -rf build/AppIcon.iconset
"$HOST_BIN" --icon build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Pomo Oppo</string>
  <key>CFBundleDisplayName</key><string>Pomo Oppo</string>
  <key>CFBundleIdentifier</key><string>app.pomooppo.PomoOppo</string>
  <key>CFBundleExecutable</key><string>PomoOppo</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD_NUMBER</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP"
echo "Built $APP ($(lipo -archs "$APP/Contents/MacOS/PomoOppo"))"

if [[ "$1" == "--install" ]]; then
  rm -rf "/Applications/Pomo Oppo.app"
  cp -R "$APP" /Applications/
  echo "Installed to /Applications/Pomo Oppo.app"
fi

if [[ "$1" == "--zip" ]]; then
  ZIP="build/PomoOppo-$VERSION.zip"
  rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  cp "$ZIP" build/PomoOppo.zip  # same file with a fixed name, for .../releases/latest/download/PomoOppo.zip
  echo "Release archive: $ZIP (and build/PomoOppo.zip)"
fi
