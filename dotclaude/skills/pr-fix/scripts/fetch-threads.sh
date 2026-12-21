#!/bin/bash
set -euo pipefail

source "$(dirname "$0")/../../../../lib/git.sh"

[[ $# -ge 2 ]] || { echo "NG 使い方: $(basename "$0") <リポジトリのパス> <PR 番号>"; exit 1; }

use_repo "$1"
pr=$2

info=$(repo_access "$repo") || { echo "$info"; exit 1; }
read -r owner name access <<< "$info"

case $access in
    write) echo "ACCESS write" ;;
    *) echo "ACCESS read（返信と解決は人がする）" ;;
esac

status=0
errors=$(mktemp)
trap 'rm -f "$errors"' EXIT
checks=$(cd "$repo" && gh pr checks "$pr" --json name,bucket,link \
    -q '.[] | select(.bucket == "fail") | "CI NG \(.name) \(.link)"' 2>"$errors") || status=$?
case $status in
    0 | 8) [[ -z $checks ]] || echo "$checks" ;;
    *) [[ $(<"$errors") == *"no checks reported"* ]] || { echo "NG gh pr checks が通らない: $(<"$errors")"; exit 1; } ;;
esac

pr_connection() {
    local label=$1 connection=$2 fields=$3 filter=$4
    gh api graphql --paginate -F owner="$owner" -F name="$name" -F pr="$pr" -f query='
query($owner: String!, $name: String!, $pr: Int!, $endCursor: String) {
  repository(owner: $owner, name: $name) {
    pullRequest(number: $pr) {
      '"$connection"'(first: 100, after: $endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes { '"$fields"' }
      }
    }
  }
}' -q ".data.repository.pullRequest.$connection.nodes[] $filter" || {
        echo "NG gh api graphql が通らない（${label}）"
        exit 1
    }
}

pr_connection THREAD reviewThreads 'id isResolved path line comments(first: 1) { nodes { author { login } body } }' '| select(.isResolved | not)
| "THREAD \(.id) \(.path):\(.line // "-") @\(.comments.nodes[0].author.login // "-"): \((.comments.nodes[0].body // "") | split("\n")[0] // "")"'
pr_connection REVIEW reviews 'author { login } state body url' '| select((.body // "") != "")
| "REVIEW \(.state) @\(.author.login // "-"): \(.body | split("\n")[0]) \(.url)"'
pr_connection COMMENT comments 'author { login } body url' '| "COMMENT @\(.author.login // "-"): \((.body // "") | split("\n")[0]) \(.url)"'
