#!/bin/bash
set -euo pipefail

devices=$(xcrun simctl list devices available -j) || { echo "NG xcrun simctl list が通らない"; exit 1; }
jq -r '[.devices[][] | select(.name | startswith("iPhone")) | .udid][0] // empty' <<<"$devices"
