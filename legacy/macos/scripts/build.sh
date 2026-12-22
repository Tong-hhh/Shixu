#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/时序.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources" build
cp LICENSE "$app/Resources/LICENSE"
cp Resources/Info.plist "$app/Info.plist"
swiftc -O -target arm64-apple-macos14 Sources/*.swift -o "$app/MacOS/Shixu"
mkdir "$tmp/AppIcon.iconset"
swift Resources/Icon.swift "$tmp/icon.png"
for size in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""; if [ "$scale" = 2 ]; then suffix="@2x"; fi
    sips -Z "$((size*scale))" "$tmp/icon.png" --out "$tmp/AppIcon.iconset/icon_${size}x${size}${suffix}.png" >/dev/null
  done
done
iconutil -c icns "$tmp/AppIcon.iconset" -o "$app/Resources/AppIcon.icns"
codesign --force --sign - "$tmp/时序.app"
codesign --verify --strict "$tmp/时序.app"
ditto "$tmp/时序.app" build/时序.app
codesign --verify --strict build/时序.app
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' build/时序.app/Contents/Info.plist)
archive="build/Shixu-$version-arm64.zip"
ditto -c -k --keepParent --norsrc build/时序.app "$archive"
ditto -x -k "$archive" "$tmp/unpacked"
diff -r build/时序.app "$tmp/unpacked/时序.app"
codesign --verify --strict "$tmp/unpacked/时序.app"
(cd build && shasum -a 256 "${archive##*/}") > "$archive.sha256"
echo "Built build/时序.app and $archive"
