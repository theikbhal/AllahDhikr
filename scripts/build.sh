#!/bin/bash
# Builds the app, installs to /Applications, creates Desktop shortcut.
set -e
cd "$(dirname "$0")/.."
APP="Allah Dhikr"
VER=$(cat VERSION 2>/dev/null || echo v0)
swift build -c release
A="build/$APP.app"; rm -rf build
mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources" build/icon.iconset
swift scripts/icon.swift build/icon.png
for s in 16 32 128 256 512; do
  sips -z $s $s build/icon.png --out build/icon.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) build/icon.png --out build/icon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns build/icon.iconset -o "$A/Contents/Resources/AppIcon.icns"
cp .build/release/AllahDhikr "$A/Contents/MacOS/AllahDhikr"
cat > "$A/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>$APP</string>
<key>CFBundleExecutable</key><string>AllahDhikr</string>
<key>CFBundleIdentifier</key><string>com.local.allahdhikr</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>${VER#v}</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PL
codesign --force --deep --sign - "$A" 2>/dev/null || true
rm -rf "/Applications/$APP.app"; cp -R "$A" /Applications/
rm -f ~/Desktop/"$APP" ~/Desktop/"$APP.app" 2>/dev/null || true
osascript -e "tell application \"Finder\" to make alias file to POSIX file \"/Applications/$APP.app\" at desktop" >/dev/null 2>&1 || ln -sf "/Applications/$APP.app" ~/Desktop/
echo "✅ Installed $VER: /Applications/$APP.app and Desktop shortcut"
open "/Applications/$APP.app"
