#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(node -p "require('./package.json').version")
npm run tauri build -- --bundles app
app="src-tauri/target/release/bundle/macos/时序.app"
plist="$app/Contents/Info.plist"
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")" = "$version"
exe=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")
codesign --force --sign - "$app"
codesign --verify --strict "$app"
mkdir -p build
name="Shixu-$version-macos-$(uname -m).zip"
ditto -c -k --keepParent --norsrc "$app" "build/$name"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ditto -x -k "build/$name" "$tmp"
codesign --verify --strict "$tmp/时序.app"
"$tmp/时序.app/Contents/MacOS/$exe" --smoke-test
(cd build && shasum -a 256 "$name" > "$name.sha256")
