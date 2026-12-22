#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(node -p "require('./package.json').version")
host=$(uname -m)
arch=${1:-$host}
target=src-tauri/target
if [[ "$arch" == "$host" ]]; then
  npm run tauri build -- --bundles app
elif [[ "$host" == x86_64 && "$arch" == arm64 ]]; then
  # Exercise the native WebView before building the Apple Silicon release.
  npm run tauri build -- --bundles app
  "$target/release/bundle/macos/时序.app/Contents/MacOS/shixu" --smoke-test
  npm run tauri build -- --bundles app --target aarch64-apple-darwin
  target="$target/aarch64-apple-darwin"
else
  echo "Unsupported macOS build: $host -> $arch" >&2
  exit 1
fi
app="$target/release/bundle/macos/时序.app"
plist="$app/Contents/Info.plist"
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")" = "$version"
exe=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")
codesign --force --sign - "$app"
codesign --verify --strict "$app"
mkdir -p build
name="Shixu-$version-macos-$arch.zip"
ditto -c -k --keepParent --norsrc "$app" "build/$name"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ditto -x -k "build/$name" "$tmp"
codesign --verify --strict "$tmp/时序.app"
binary="$tmp/时序.app/Contents/MacOS/$exe"
lipo "$binary" -verify_arch "$arch"
if [[ "$arch" == "$host" ]]; then
  "$binary" --smoke-test
fi
(cd build && shasum -a 256 "$name" > "$name.sha256")
