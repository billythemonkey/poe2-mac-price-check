#!/bin/sh
# Builds PoE2MacPriceCheck.app next to price.py (the app finds the script beside itself).
set -e
cd "$(dirname "$0")"
APP=PoE2MacPriceCheck.app
mkdir -p "$APP/Contents/MacOS"
swiftc -O PriceCheck.swift -o "$APP/Contents/MacOS/PoE2MacPriceCheck"
cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>local.poe2macpricecheck</string>
  <key>CFBundleName</key><string>PoE2MacPriceCheck</string>
  <key>CFBundleExecutable</key><string>PoE2MacPriceCheck</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSUIElement</key><true/>
</dict></plist>
EOF
# a stable signing identity, if you have one, keeps macOS permissions across rebuilds; otherwise sign ad-hoc (-)
ID="Local Self-Signed"
security find-identity -v -p codesigning | grep -q "\"$ID\"" || ID=-
codesign --force -s "$ID" "$APP"
echo "Built: open $APP"
