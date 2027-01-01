#!/bin/bash
# Builds dist/MeetInk.app and dist/MeetInk-<version>.dmg.
# Env: VERSION, SPARKLE_PUBLIC_KEY, SIGN_IDENTITY (all required).
set -euo pipefail
cd "$(dirname "$0")/.."
: "${VERSION:?}" "${SPARKLE_PUBLIC_KEY:?}" "${SIGN_IDENTITY:?}"

scripts/fetch-tinyasr.sh

flags=(-c release --arch arm64 --arch x86_64)
swift build "${flags[@]}"
bin=$(swift build "${flags[@]}" --show-bin-path)

app=dist/MeetInk.app
rm -rf dist
mkdir -p "$app/Contents/MacOS" "$app/Contents/Frameworks"
cp "$bin/MeetInk" "$app/Contents/MacOS/"
ditto "$bin/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
cp Resources/Info.plist "$app/Contents/"
mkdir -p "$app/Contents/Resources/Models"
cp vendor/models/vi.tzf vendor/models/silero_vad.onnx "$app/Contents/Resources/Models/"
cp vendor/tinyasr/LICENSE "$app/Contents/Resources/TinyASR-LICENSE.txt"
cp Resources/THIRD-PARTY.txt Resources/AppIcon.icns "$app/Contents/Resources/"
plist="$app/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" \
    -c "Set :CFBundleVersion $VERSION" \
    -c "Set :SUPublicEDKey $SPARKLE_PUBLIC_KEY" "$plist"

# Sign inside out, as Sparkle requires.
sign() { codesign --force --sign "$SIGN_IDENTITY" "$@"; }
sparkle="$app/Contents/Frameworks/Sparkle.framework"
sign "$sparkle/Versions/B/XPCServices/Installer.xpc"
sign --preserve-metadata=entitlements "$sparkle/Versions/B/XPCServices/Downloader.xpc"
sign "$sparkle/Versions/B/Autoupdate"
sign "$sparkle/Versions/B/Updater.app"
sign "$sparkle"
sign "$app"
codesign --verify --deep --strict "$app"

staging=dist/dmg
mkdir -p "$staging"
ditto "$app" "$staging/MeetInk.app"
ln -s /Applications "$staging/Applications"
hdiutil create -volname MeetInk -srcfolder "$staging" -ov -format UDZO "dist/MeetInk-$VERSION.dmg"
rm -rf "$staging"
