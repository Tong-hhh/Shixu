#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc Sources/Model.swift Sources/Activity.swift Sources/Snapshots.swift Tests/Tests.swift -o "$tmp/tests"
TZ=Asia/Hong_Kong "$tmp/tests"
TZ=America/Los_Angeles "$tmp/tests"

# Read the same data in other time zones, including a change of calendar day.
TZ=Asia/Hong_Kong "$tmp/tests" write "$tmp/periods.json"
TZ=Europe/London "$tmp/tests" read "$tmp/periods.json"
TZ=America/Los_Angeles "$tmp/tests" read "$tmp/periods.json"
TZ=America/Los_Angeles "$tmp/tests" write "$tmp/dst.json"
TZ=Asia/Hong_Kong "$tmp/tests" read "$tmp/dst.json"
