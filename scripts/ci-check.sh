#!/usr/bin/env bash
# Surface build errors in the public check summary without uploading full logs.
set -euo pipefail
log=$(mktemp)
trap 'rm -f "$log"' EXIT
if "$@" 2>&1 | tee "$log"; then
  exit 0
fi
tail -n 20 "$log" | sed 's/%/%25/g;s/\r//g' | awk 'BEGIN {printf "::error::"} {printf "%s%%0A", $0} END {print ""}'
exit 1
