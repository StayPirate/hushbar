#!/bin/sh
# Builds build/Hushbar.app with an ad-hoc signature, which needs no Apple Developer account.
# Set VERSION to override the version in Info.plist.
set -eu
cd "$(dirname "$0")/.."

app="build/Hushbar.app"

swift build -c release --product Hushbar
binary="$(swift build -c release --show-bin-path)/Hushbar"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp Support/Info.plist "$app/Contents/Info.plist"
cp "$binary" "$app/Contents/MacOS/Hushbar"
if [ -n "${VERSION:-}" ]; then
    plutil -replace CFBundleShortVersionString -string "$VERSION" "$app/Contents/Info.plist"
    plutil -replace CFBundleVersion -string "$VERSION" "$app/Contents/Info.plist"
fi

codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Built $app"
