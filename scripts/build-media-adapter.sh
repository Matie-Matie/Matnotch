#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ADAPTER_SOURCE="Vendor/mediaremote-adapter"
ADAPTER_OUTPUT=".build/media/MediaRemoteAdapter.framework"
mkdir -p "$ADAPTER_OUTPUT"
xcrun clang -dynamiclib -fobjc-arc -fvisibility=default \
  -mmacosx-version-min=14.0 \
  -I "$ADAPTER_SOURCE/include" -I "$ADAPTER_SOURCE/src" \
  "$ADAPTER_SOURCE"/src/adapter/*.m \
  "$ADAPTER_SOURCE"/src/private/*.m \
  "$ADAPTER_SOURCE"/src/utility/*.m \
  -framework Foundation -framework AppKit -framework UniformTypeIdentifiers \
  -install_name '@rpath/MediaRemoteAdapter.framework/MediaRemoteAdapter' \
  -o "$ADAPTER_OUTPUT/MediaRemoteAdapter"
cat > "$ADAPTER_OUTPUT/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.vandenbe.MediaRemoteAdapter</string>
<key>CFBundleExecutable</key><string>MediaRemoteAdapter</string>
<key>CFBundlePackageType</key><string>FMWK</string>
<key>CFBundleVersion</key><string>0.1.0</string>
</dict></plist>
PLIST
codesign --force --sign - --timestamp=none "$ADAPTER_OUTPUT"
