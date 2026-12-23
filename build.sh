#!/bin/bash
# Builds "Keychron Lights.app" into ./build (automated compile check + bundle + ad-hoc sign).
set -euo pipefail
cd "$(dirname "$0")"
APP="build/Keychron Lights.app"
mkdir -p build
[ -d "$APP" ] && mv "$APP" "$HOME/.Trash/Keychron Lights build $(date +%s).app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O -swift-version 5 -target arm64-apple-macos14.2 \
  -framework SwiftUI -framework AppKit -framework IOKit -framework CoreAudio -framework AudioToolbox \
  src/*.swift -o "$APP/Contents/MacOS/Keychron Lights"
swiftc -O make_icon.swift -o build/make_icon
build/make_icon build/icon1024.png
[ -d build/AppIcon.iconset ] && mv build/AppIcon.iconset "$HOME/.Trash/AppIcon.iconset.$(date +%s)"
mkdir build/AppIcon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s build/icon1024.png --out build/AppIcon.iconset/icon_${s}x${s}.png >/dev/null
  d=$((s*2)); sips -z $d $d build/icon1024.png --out build/AppIcon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Keychron Lights</string>
<key>CFBundleDisplayName</key><string>Keychron Lights</string>
<key>CFBundleExecutable</key><string>Keychron Lights</string>
<key>CFBundleIdentifier</key><string>com.codie.keychronlights</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>LSMinimumSystemVersion</key><string>14.2</string>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>NSAudioCaptureUsageDescription</key><string>Music Sync listens to what your Mac is playing so the keyboard lights can pulse to it. Nothing is recorded or saved.</string>
</dict></plist>
PL
xattr -cr "$APP"
codesign --force --deep -s - "$APP"
echo BUILD_OK
