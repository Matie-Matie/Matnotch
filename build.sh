#!/usr/bin/env bash
# Mattch — build + bundle script.
# Usage:
#   ./build.sh            # release build + bundle
#   ./build.sh debug      # debug build + bundle
#   ./build.sh release run
set -euo pipefail
cd "$(dirname "$0")"

CONFIG="${1:-release}"
ACTION="${2:-}"

APP_NAME="Mattch"
APP_BUNDLE=".build/${APP_NAME}.app"

echo "==> swift build ($CONFIG)"
swift build -c "$CONFIG" --product "$APP_NAME"

BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"
BIN_PATH="${BIN_DIR}/${APP_NAME}"

if [[ ! -f "$BIN_PATH" ]]; then
  echo "error: binary not found at ${BIN_PATH}" >&2
  exit 1
fi

echo "==> building music detection helper"
./scripts/build-media-adapter.sh

echo "==> assembling ${APP_BUNDLE}"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"
cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/${APP_NAME}"
cp Resources/Info.plist "$APP_BUNDLE/Contents/Info.plist"
mkdir -p "$APP_BUNDLE/Contents/Frameworks"
cp -R .build/media/MediaRemoteAdapter.framework "$APP_BUNDLE/Contents/Frameworks/"
cp Vendor/mediaremote-adapter/bin/mediaremote-adapter.pl "$APP_BUNDLE/Contents/Resources/"
cp Vendor/mediaremote-adapter/LICENSE "$APP_BUNDLE/Contents/Resources/MediaRemoteAdapter-LICENSE"
printf 'APPL????' > "$APP_BUNDLE/Contents/PkgInfo"

# Ad-hoc sign so macOS keeps the bundle identity stable across rebuilds.
if codesign --force --sign - --timestamp=none "$APP_BUNDLE" >/dev/null 2>&1; then
  echo "==> signed (ad-hoc)"
else
  echo "warning: ad-hoc codesign failed; app will still run locally" >&2
fi

echo "==> built ${APP_BUNDLE}"

if [[ "$ACTION" == "run" ]]; then
  echo "==> launching"
  open "$APP_BUNDLE"
fi
