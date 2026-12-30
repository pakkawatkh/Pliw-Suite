#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_DIR"

APP_NAME="Pliw Suite"
EXEC_NAME="pliw-suite"
BUNDLE_ID="com.local.pliw-suite"
VERSION="0.1.0"
BUILD_NUM="1"
SIGN_IDENTITY="PliwDeveloper"

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

echo "🔨 Building $APP_NAME (Release)..."
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/$EXEC_NAME"
APP_BUNDLE="$PROJECT_DIR/.build/$APP_NAME.app"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$EXEC_NAME"

# Generate AppIcon.icns if missing, then copy into bundle
if [ ! -f "$PROJECT_DIR/Resources/AppIcon.icns" ] && [ -f "$PROJECT_DIR/scripts/generate_icon.swift" ]; then
  echo "🎨 Generating AppIcon.icns..."
  swift "$PROJECT_DIR/scripts/generate_icon.swift" "$PROJECT_DIR/Resources/AppIcon.icns"
fi
if [ -f "$PROJECT_DIR/Resources/AppIcon.icns" ]; then
  cp "$PROJECT_DIR/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

# Compile ArcFaceFP16.mlpackage from Pliw-Face if present
MLPACKAGE="$PROJECT_DIR/../Pliw-Face/Resources/ArcFaceFP16.mlpackage"
if [ -d "$MLPACKAGE" ]; then
  echo "🧠 Compiling ArcFaceFP16.mlpackage..."
  xcrun coremlcompiler compile "$MLPACKAGE" "$APP_BUNDLE/Contents/Resources"
fi

# Bundle original app icons for all 5 modules
ICONS_DIR="$APP_BUNDLE/Contents/Resources/ModuleIcons"
mkdir -p "$ICONS_DIR"
[ -f "$PROJECT_DIR/../Monkey-Tools/Resources/AppIcon.icns" ] && cp "$PROJECT_DIR/../Monkey-Tools/Resources/AppIcon.icns" "$ICONS_DIR/MonkeyTools.icns"
[ -f "$PROJECT_DIR/../Pliw-Pad/Resources/AppIcon.icns" ] && cp "$PROJECT_DIR/../Pliw-Pad/Resources/AppIcon.icns" "$ICONS_DIR/PliwPad.icns"
[ -f "$PROJECT_DIR/../Pliw-Face/Resources/AppIcon.icns" ] && cp "$PROJECT_DIR/../Pliw-Face/Resources/AppIcon.icns" "$ICONS_DIR/PliwFace.icns"
[ -f "$PROJECT_DIR/../Pliw-Mix/Resources/AppIcon.icns" ] && cp "$PROJECT_DIR/../Pliw-Mix/Resources/AppIcon.icns" "$ICONS_DIR/PliwMix.icns"
[ -f "$PROJECT_DIR/../Pliw-Notch/Resources/AppIcon.icns" ] && cp "$PROJECT_DIR/../Pliw-Notch/Resources/AppIcon.icns" "$ICONS_DIR/PliwNotch.icns"

cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>$EXEC_NAME</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleDisplayName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleVersion</key>
    <string>$BUILD_NUM</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.2</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSCameraUsageDescription</key>
    <string>Pliw Suite uses the camera only when Pliw Face is enabled and your Mac is locked.</string>
    <key>NSAudioCaptureUsageDescription</key>
    <string>Pliw Suite captures per-app system audio only when Pliw Mix is enabled.</string>
    <key>NSAppleEventsUsageDescription</key>
    <string>Pliw Suite interacts with Finder only when Pliw Notch Finder actions are used.</string>
    <key>NSPhotoLibraryUsageDescription</key>
    <string>Pliw Suite accesses Photos only when you open the Photos tab in Pliw Notch.</string>
</dict>
</plist>
EOF

echo "🔏 Signing $APP_NAME with $SIGN_IDENTITY..."
if security find-identity -v -p codesigning | grep -q "$SIGN_IDENTITY"; then
  codesign --force --deep --sign "$SIGN_IDENTITY" --identifier "$BUNDLE_ID" "$APP_BUNDLE"
else
  echo "⚠️  $SIGN_IDENTITY not found; falling back to ad-hoc sign"
  codesign --force --deep --sign - --identifier "$BUNDLE_ID" "$APP_BUNDLE"
fi

echo "📦 Installing to /Applications/$APP_NAME.app..."
rm -rf "/Applications/$APP_NAME.app"
cp -R "$APP_BUNDLE" "/Applications/$APP_NAME.app"
codesign --verify --deep --strict "/Applications/$APP_NAME.app"
touch "/Applications/$APP_NAME.app"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/$APP_NAME.app" >/dev/null 2>&1 || true

echo "✅ Built and installed /Applications/$APP_NAME.app"
