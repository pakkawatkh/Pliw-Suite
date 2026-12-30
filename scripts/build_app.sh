#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_DIR"

APP_NAME="Pliw Suite"
EXEC_NAME="pliw-suite"
BUNDLE_ID="com.local.pliw-suite"
VERSION="0.2.0"
BUILD_NUM="2"
SIGN_IDENTITY="PliwDeveloper"
MANIFEST_URL="${MODULES_MANIFEST_URL:-https://github.com/pakkawatkh/Pliw-Suite/releases/latest/download/manifest.json}"

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

echo "🔨 Building thin $APP_NAME host (Release)..."
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
BIN_PATH="$BIN_DIR/$EXEC_NAME"
API_DYLIB="$BIN_DIR/libPliwSuitePluginAPI.dylib"

APP_BUNDLE="$PROJECT_DIR/.build/$APP_NAME.app"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources" "$APP_BUNDLE/Contents/Frameworks"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$EXEC_NAME"
cp "$API_DYLIB" "$APP_BUNDLE/Contents/Frameworks/libPliwSuitePluginAPI.dylib"

# Configure @rpath so host and dynamically loaded .bundle plugins resolve libPliwSuitePluginAPI.dylib
install_name_tool -id "@executable_path/../Frameworks/libPliwSuitePluginAPI.dylib" "$APP_BUNDLE/Contents/Frameworks/libPliwSuitePluginAPI.dylib"
OLD_API_DEP="$(otool -L "$APP_BUNDLE/Contents/MacOS/$EXEC_NAME" | awk '/libPliwSuitePluginAPI\.dylib/ {print $1}' | head -n 1 || true)"
if [ -n "$OLD_API_DEP" ]; then
  install_name_tool -change "$OLD_API_DEP" "@executable_path/../Frameworks/libPliwSuitePluginAPI.dylib" "$APP_BUNDLE/Contents/MacOS/$EXEC_NAME"
fi
install_name_tool -add_rpath "@executable_path/../Frameworks" "$APP_BUNDLE/Contents/MacOS/$EXEC_NAME" 2>/dev/null || true

# Generate AppIcon.icns if missing, then copy into bundle
if [ ! -f "$PROJECT_DIR/Resources/AppIcon.icns" ] && [ -f "$PROJECT_DIR/scripts/generate_icon.swift" ]; then
  echo "🎨 Generating AppIcon.icns..."
  swift "$PROJECT_DIR/scripts/generate_icon.swift" "$PROJECT_DIR/Resources/AppIcon.icns"
fi
if [ -f "$PROJECT_DIR/Resources/AppIcon.icns" ]; then
  cp "$PROJECT_DIR/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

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
    <key>PliwSuiteModulesManifestURL</key>
    <string>$MANIFEST_URL</string>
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
  codesign --force --sign "$SIGN_IDENTITY" "$APP_BUNDLE/Contents/Frameworks/libPliwSuitePluginAPI.dylib"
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

echo "✅ Built thin host /Applications/$APP_NAME.app ($(du -sh "/Applications/$APP_NAME.app" | awk '{print $1}'))"
