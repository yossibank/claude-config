#!/bin/bash
set -euo pipefail

udid=$(xcrun simctl list devices available -j | jq -r '[.devices[][] | select(.name | startswith("iPhone")) | .udid][0] // empty') || {
    echo "NG xcrun simctl が失敗した" >&2
    exit 1
}
echo "$udid"
