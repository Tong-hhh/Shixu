#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc -D SCREENSHOTS Sources/*.swift scripts/Screenshots.swift -o "$tmp/preview"
mkdir -p docs/screenshots
"$tmp/preview"
