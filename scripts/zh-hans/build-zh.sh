#!/bin/zsh
# Build, strip, ad-hoc re-sign, verify, and optionally install/package the Simplified Chinese (zh-Hans) build of Compositor.
#
# Usage:
#   scripts/zh-hans/build-zh.sh                  # Build Release app into dist/Compositor.app
#   scripts/zh-hans/build-zh.sh --install        # Also install to /Applications/Compositor.app (backs up original once)
#   scripts/zh-hans/build-zh.sh --zip            # Also package dist/Compositor-<version>-zh-Hans-arm64.zip + SHA256
#   scripts/zh-hans/build-zh.sh --install --zip  # Both install and package zip
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
APP_NAME="Compositor"
INSTALL=false
MAKE_ZIP=false
KEEP_DERIVED=false
DERIVED="${DERIVED_DATA_PATH:-$HOME/Library/Caches/CompositorZhBuild}"
DIST="$PROJECT_DIR/dist"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --install) INSTALL=true ;;
    --zip) MAKE_ZIP=true ;;
    --keep-derived) KEEP_DERIVED=true ;;
    --derived-data) DERIVED="$2"; shift ;;
    -h|--help)
      sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

echo "==> Checking Simplified Chinese String Catalogs"
python3 "$PROJECT_DIR/scripts/zh-hans/check-l10n.py"

settings=$(xcodebuild -project "$PROJECT_DIR/$APP_NAME.xcodeproj" -scheme "$APP_NAME" -configuration Release -showBuildSettings 2>/dev/null)
VERSION=$(print -r -- "$settings" | awk -F' = ' '/ MARKETING_VERSION = /{print $2; exit}')
BUILD=$(print -r -- "$settings" | awk -F' = ' '/ CURRENT_PROJECT_VERSION = /{print $2; exit}')
echo "==> Building $APP_NAME $VERSION ($BUILD) [zh-Hans]"

mkdir -p "$DERIVED" "$DIST"

xcodebuild \
  -project "$PROJECT_DIR/$APP_NAME.xcodeproj" \
  -scheme "$APP_NAME" \
  -configuration Release \
  -destination "platform=macOS,arch=arm64" \
  -derivedDataPath "$DERIVED" \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="-" \
  DEVELOPMENT_TEAM="" \
  DEBUG_INFORMATION_FORMAT=dwarf \
  build

BUILT_APP="$DERIVED/Build/Products/Release/$APP_NAME.app"
STRINGSDATA_DIR="$DERIVED/Build/Intermediates.noindex/$APP_NAME.build/Release/$APP_NAME.build/Objects-normal/arm64"

echo "==> Checking compiler-extracted SwiftUI keys against Localizable.xcstrings"
python3 "$PROJECT_DIR/scripts/zh-hans/check-l10n.py" --stringsdata-dir "$STRINGSDATA_DIR"

OUT_APP="$DIST/$APP_NAME.app"
rm -rf "$OUT_APP"
ditto "$BUILT_APP" "$OUT_APP"

echo "==> Stripping debug symbols to keep bundle slim"
strip -x "$OUT_APP/Contents/MacOS/$APP_NAME"
strip -x "$OUT_APP/Contents/MacOS/compositor-mcp"

echo "==> Re-signing nested frameworks and app bundle with ad-hoc signature"
SPARKLE="$OUT_APP/Contents/Frameworks/Sparkle.framework"
if [[ -d "$SPARKLE" ]]; then
  codesign --force --sign - "$SPARKLE/Versions/B/XPCServices/Downloader.xpc"
  codesign --force --sign - "$SPARKLE/Versions/B/XPCServices/Installer.xpc"
  codesign --force --sign - "$SPARKLE/Versions/B/Autoupdate"
  codesign --force --sign - "$SPARKLE/Versions/B/Updater.app"
  codesign --force --sign - "$SPARKLE"
fi
codesign --force --sign - "$OUT_APP/Contents/MacOS/compositor-mcp"
codesign --force --sign - "$OUT_APP"
codesign --verify --deep --strict "$OUT_APP"

echo "==> Verifying compiled zh-Hans localization resources"
ZH_STRINGS="$OUT_APP/Contents/Resources/zh-Hans.lproj/Localizable.strings"
[[ -f "$ZH_STRINGS" ]] || { echo "Missing $ZH_STRINGS" >&2; exit 1; }
plutil -lint "$ZH_STRINGS" >/dev/null
plutil -lint "$OUT_APP/Contents/Resources/zh-Hans.lproj/InfoPlist.strings" >/dev/null

SIZE=$(du -sh "$OUT_APP" | awk '{print $1}')
echo "==> Built $OUT_APP ($SIZE)"

if [[ "$MAKE_ZIP" == true ]]; then
  ZIP_PATH="$DIST/$APP_NAME-$VERSION-zh-Hans-arm64.zip"
  rm -f "$ZIP_PATH" "$ZIP_PATH.sha256"
  ditto -c -k --sequesterRsrc --keepParent "$OUT_APP" "$ZIP_PATH"
  (cd "$DIST" && shasum -a 256 "$(basename "$ZIP_PATH")" > "$(basename "$ZIP_PATH").sha256")
  echo "==> Packaged $ZIP_PATH ($(du -sh "$ZIP_PATH" | awk '{print $1}'))"
fi

if [[ "$INSTALL" == true ]]; then
  TARGET="/Applications/$APP_NAME.app"
  if pgrep -x "$APP_NAME" >/dev/null 2>&1; then
    echo "==> Quitting running $APP_NAME"
    osascript -e "tell application \"$APP_NAME\" to quit" >/dev/null 2>&1 || true
    sleep 1
    pkill -x "$APP_NAME" >/dev/null 2>&1 || true
  fi
  if [[ -d "$TARGET" ]]; then
    # Back up the official Developer ID app once if not already backed up.
    BACKUP="$PROJECT_DIR/../$APP_NAME-$VERSION-en-backup.app"
    if [[ ! -d "$BACKUP" ]] && codesign -dv "$TARGET" 2>&1 | grep -q "TeamIdentifier=3E4X3B9Z9T"; then
      echo "==> Backing up official English app to $BACKUP"
      ditto "$TARGET" "$BACKUP"
    fi
    rm -rf "$TARGET"
  fi
  ditto "$OUT_APP" "$TARGET"
  xattr -cr "$TARGET" 2>/dev/null || true
  codesign --verify --deep --strict "$TARGET"
  echo "==> Installed to $TARGET"
fi

if [[ "$KEEP_DERIVED" == false ]]; then
  rm -rf "$DERIVED"
fi

echo "==> Done!"
