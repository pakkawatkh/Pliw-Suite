#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILDER_DIR="$PROJECT_DIR/ModulesBuilder"
OUT_DIR="$PROJECT_DIR/.build/modules"
SIGN_IDENTITY="PliwDeveloper"
VERSION="0.1.0"

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

echo "🔨 Building all 5 Pliw Suite module plugins (Release)..."
cd "$BUILDER_DIR"
swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

build_bundle() {
  local ID="$1"
  local DYLIB_NAME="$2"
  local PRINCIPAL="$3"
  local ICON_SRC="$4"
  local EXTRA_MLPACKAGE="${5:-}"

  local BUNDLE_DIR="$OUT_DIR/${ID}.bundle"
  mkdir -p "$BUNDLE_DIR/Contents/MacOS" "$BUNDLE_DIR/Contents/Resources"

  local DYLIB_PATH="$BIN_DIR/lib${DYLIB_NAME}.dylib"
  local EXEC_DEST="$BUNDLE_DIR/Contents/MacOS/${DYLIB_NAME}"
  cp "$DYLIB_PATH" "$EXEC_DEST"

  # Point PluginAPI dependency straight to the running Pliw Suite host Frameworks dir
  local OLD_API_DEP
  OLD_API_DEP="$(otool -L "$EXEC_DEST" | awk '/libPliwSuitePluginAPI\.dylib/ {print $1}' | head -n 1 || true)"
  if [ -n "$OLD_API_DEP" ]; then
    install_name_tool -change "$OLD_API_DEP" "@executable_path/../Frameworks/libPliwSuitePluginAPI.dylib" "$EXEC_DEST"
  fi
  install_name_tool -id "@rpath/${DYLIB_NAME}" "$EXEC_DEST"

  if [ -f "$ICON_SRC" ]; then
    cp "$ICON_SRC" "$BUNDLE_DIR/Contents/Resources/AppIcon.icns"
  fi

  if [ -n "$EXTRA_MLPACKAGE" ] && [ -d "$EXTRA_MLPACKAGE" ]; then
    echo "🧠 Compiling ArcFaceFP16.mlpackage into ${ID}.bundle..."
    xcrun coremlcompiler compile "$EXTRA_MLPACKAGE" "$BUNDLE_DIR/Contents/Resources"
  fi

  cat > "$BUNDLE_DIR/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>${DYLIB_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.pliw-suite.module.${ID}</string>
    <key>CFBundleName</key>
    <string>${DYLIB_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>BNDL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>NSPrincipalClass</key>
    <string>${PRINCIPAL}</string>
</dict>
</plist>
EOF

  if security find-identity -v -p codesigning | grep -q "$SIGN_IDENTITY"; then
    codesign --force --deep --sign "$SIGN_IDENTITY" "$BUNDLE_DIR"
  else
    codesign --force --deep --sign - "$BUNDLE_DIR"
  fi

  local ZIP_PATH="$OUT_DIR/${ID}.zip"
  ditto -c -k --keepParent "$BUNDLE_DIR" "$ZIP_PATH"
  rm -rf "$BUNDLE_DIR"
  echo "📦 Packaged $(basename "$ZIP_PATH") ($(du -sh "$ZIP_PATH" | awk '{print $1}'))"
}

build_bundle "monkey-tools" "MonkeyToolsPlugin" "MonkeyToolsPluginEntry" "$PROJECT_DIR/../Monkey-Tools/Resources/AppIcon.icns"
build_bundle "pliw-pad"     "PliwPadPlugin"     "PliwPadPluginEntry"     "$PROJECT_DIR/../Pliw-Pad/Resources/AppIcon.icns"
build_bundle "pliw-face"    "PliwFacePlugin"    "PliwFacePluginEntry"    "$PROJECT_DIR/../Pliw-Face/Resources/AppIcon.icns" "$PROJECT_DIR/../Pliw-Face/Resources/ArcFaceFP16.mlpackage"
build_bundle "pliw-mix"     "PliwMixPlugin"     "PliwMixPluginEntry"     "$PROJECT_DIR/../Pliw-Mix/Resources/AppIcon.icns"
build_bundle "pliw-notch"   "PliwNotchPlugin"   "PliwNotchPluginEntry"   "$PROJECT_DIR/../Pliw-Shelf/Resources/AppIcon.icns"

# Generate manifest.json with real byte sizes, SHA-256 checksums, and optional remote downloadURL
BASE_URL="${MODULES_BASE_URL:-https://github.com/pakkawatkh/Pliw-Suite/releases/download/modules-v${VERSION}}"
python3 - "$OUT_DIR" "$VERSION" "$BASE_URL" <<'PY'
import hashlib, json, os, sys
out_dir, version, base_url = sys.argv[1], sys.argv[2], sys.argv[3].rstrip("/")
ids = ["monkey-tools", "pliw-pad", "pliw-face", "pliw-mix", "pliw-notch"]
modules = []
for mid in ids:
    fn = f"{mid}.zip"
    path = os.path.join(out_dir, fn)
    size = os.path.getsize(path)
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    entry = {
        "id": mid,
        "version": version,
        "sizeBytes": size,
        "sha256": h.hexdigest(),
        "filename": fn,
    }
    if base_url:
        entry["downloadURL"] = f"{base_url}/{fn}"
    modules.append(entry)
manifest_path = os.path.join(out_dir, "manifest.json")
with open(manifest_path, "w", encoding="utf-8") as f:
    json.dump({"schemaVersion": 1, "modules": modules}, f, indent=2)
print(f"✅ Wrote {manifest_path}")
PY
