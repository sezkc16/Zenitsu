#!/bin/bash
set -e
cd "$(dirname "$0")/../.."
mkdir -p build/Payload/AdminZenitsu.app

SDK=$(xcrun --sdk iphoneos --show-sdk-path)
echo "SDK: $SDK"

xcrun swiftc \
  -sdk "$SDK" \
  -target arm64-apple-ios14.0 \
  -O \
  -o build/Payload/AdminZenitsu.app/AdminZenitsu \
  adminapp/src/main.swift \
  -framework UIKit \
  -framework Foundation

cat > build/Payload/AdminZenitsu.app/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>ZenitsuAdmin</string>
    <key>CFBundleExecutable</key>
    <string>AdminZenitsu</string>
    <key>CFBundleIdentifier</key>
    <string>com.zenitsu.admin</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>MinimumOSVersion</key>
    <string>14.0</string>
    <key>UISupportedInterfaceOrientations</key>
    <array>
        <string>UIInterfaceOrientationPortrait</string>
    </array>
    <key>UIRequiresFullScreen</key>
    <true/>
</dict>
</plist>
PLIST

cd build
zip -qr ZenitsuAdmin.ipa Payload
cd ..
echo "Built build/ZenitsuAdmin.ipa"
ls -lh build/ZenitsuAdmin.ipa
