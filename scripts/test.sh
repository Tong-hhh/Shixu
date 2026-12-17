#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc Sources/Model.swift Tests/Tests.swift -o "$tmp/tests"
TZ=Asia/Hong_Kong "$tmp/tests"
TZ=America/Los_Angeles "$tmp/tests"
