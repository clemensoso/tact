#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/prepare-cache.sh"
swiftc -module-cache-path "$ROOT/build/module-cache" \
    "$ROOT/Sources/PushTest.swift" "$ROOT/Tests/PushTests.swift" \
    -framework UserNotifications -o "$ROOT/build/push-tests"
"$ROOT/build/push-tests"
