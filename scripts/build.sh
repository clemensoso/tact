#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARCH="${ARCH:-$(uname -m)}"
case "$ARCH" in arm64|x86_64) ;; *) echo "Unsupported architecture: $ARCH" >&2; exit 1 ;; esac
BUILD="$ROOT/build"
APP="$BUILD/tact.app"
source "$ROOT/scripts/prepare-cache.sh"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -module-cache-path "$BUILD/module-cache" -O \
    "$ROOT"/Sources/*.swift -framework IOKit \
    -target "$ARCH-apple-macosx14.0" -o "$APP/Contents/MacOS/tact"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>tact</string>
<key>CFBundleIdentifier</key><string>com.clemensoso.tact</string>
<key>CFBundleName</key><string>tact</string>
<key>CFBundleDisplayName</key><string>tact</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.5.0</string>
<key>CFBundleVersion</key><string>5</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSInputMonitoringUsageDescription</key><string>Exchange haptic feedback reports with your MX Master 4.</string>
</dict></plist>
PLIST
cp "$ROOT/LICENSE" "$ROOT/THIRD_PARTY_NOTICES.md" "$APP/Contents/Resources/"
cp "$ROOT/Brand/icon.png" "$APP/Contents/Resources/AppIcon.png"
/usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon.png" "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
python3 "$ROOT/scripts/package-extensions.py"
echo "Built: $APP"
