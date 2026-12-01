#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/prepare-cache.sh"
swiftc -module-cache-path "$ROOT/build/module-cache" \
    "$ROOT/Sources/SetupFlow.swift" "$ROOT/Sources/MouseConnection.swift" "$ROOT/Sources/SystemSettings.swift" "$ROOT/Tests/SetupTests.swift" \
    -framework IOKit -framework UserNotifications -o "$ROOT/build/setup-tests"
"$ROOT/build/setup-tests"
