#!/bin/bash
#
# Builds ColorClip into a standalone ColorClip.app bundle using SwiftPM.
# No Xcode project required — only the Swift toolchain from Xcode Command
# Line Tools (`xcode-select --install`).
#
# Usage:  ./build.sh
#
set -eo pipefail
cd "$(dirname "$0")"

APP_NAME="ColorClip"
DIST_DIR="dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"

echo "==> Building (swift build -c release)…"
if ! swift build -c release; then
  echo ""
  echo "❌ Swift build failed. See errors above." >&2
  echo "   Make sure Command Line Tools are installed: xcode-select --install" >&2
  exit 1
fi

BIN_DIR="$(swift build -c release --show-bin-path)"
BIN_PATH="$BIN_DIR/$APP_NAME"

if [ ! -f "$BIN_PATH" ]; then
  echo "Build output not found at $BIN_PATH" >&2
  exit 1
fi

echo "==> Assembling $APP_BUNDLE…"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp Info.plist "$APP_BUNDLE/Contents/Info.plist"

# --- App icon (optional, requires iconutil + sips which ship with macOS) ---
ICON_SRC="Resources/AppIcon.png"
if [ -f "$ICON_SRC" ] && command -v iconutil >/dev/null 2>&1; then
  ICONSET=".build/AppIcon.iconset"
  rm -rf "$ICONSET"
  mkdir -p "$ICONSET"
  make_icon() { sips -s format png -z "$2" "$2" "$ICON_SRC" --out "$ICONSET/$1.png" >/dev/null 2>&1 || true; }
  make_icon "icon_16x16"       16
  make_icon "icon_16x16@2x"    32
  make_icon "icon_32x32"       32
  make_icon "icon_32x32@2x"    64
  make_icon "icon_128x128"     128
  make_icon "icon_128x128@2x"  256
  make_icon "icon_256x256"     256
  make_icon "icon_256x256@2x"  512
  make_icon "icon_512x512"     512
  make_icon "icon_512x512@2x"  1024
  iconutil -c icns "$ICONSET" -o "$APP_BUNDLE/Contents/Resources/AppIcon.icns" >/dev/null 2>&1 || \
    echo "   (iconutil failed — skipping icon)"
else
  echo "   (no AppIcon.png or iconutil — skipping icon)"
fi

# --- Ad-hoc code sign so Gatekeeper is smoother on first launch ---
codesign --force --sign - "$APP_BUNDLE" >/dev/null 2>&1 || \
  echo "   (codesign not available — skipping sign)"

echo ""
echo "✅ Done."
echo "   Bundle: $APP_BUNDLE"
echo "   Open it with:  open \"$APP_BUNDLE\""
echo "   Tip: drag it into /Applications for a permanent install."
echo "   First launch may need: right-click → Open (unsigned build)."
