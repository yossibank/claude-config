#!/bin/bash
set -euo pipefail

source "$(dirname "$0")/../../../../lib/git.sh"

[[ $# -ge 2 ]] || { echo "NG 使い方: $(basename "$0") <リポジトリのパス> <base のブランチ>"; exit 1; }

use_repo "$1"
base=$(merge_base_of "$repo" "$2") || { echo "$base"; exit 1; }
status=$("$(dirname "$0")/run-check.sh" "$repo" --status) || { grep '^NG' <<< "$status" || echo "NG run-check.sh --status が失敗した"; exit 1; }
size=$("$(dirname "$0")/classify-diff.sh" "$repo" "$2") || { echo "$size"; exit 1; }
size=${size%%$'\n'*}
shift 2

record=$(git_file "$repo" pr-checks)
body=$(git_file "$repo" pr-body.txt)

size_row() {
    local weight lines review mark

    [[ -n $1 ]] || return 0
    IFS='|' read -r weight lines _ review <<< "$1"
    weight=${weight// /}
    lines=${lines# }
    lines=${lines% }
    review=${review# }
    case $weight in
        large) mark=🔴 ;;
        small) mark=🟡 ;;
        *) mark=⚪ ;;
    esac
    echo "| 差分の重さ | ${mark} ${weight}・${lines}。${review} |"
}

{
    echo "## 🎯 目的"
    echo
    echo "<何がなぜ変わるかを 1〜2 文で>"
    echo
    echo "## 📝 変更"
    echo
    echo "| ファイル | 変えたこと |"
    echo "| --- | --- |"
    changed_paths "$repo" "$base" | tr '\0' '\n' | sort -u | sed 's/|/\\|/g; s/.*/| `&` | |/'
    echo
    echo "## 🧪 確認"
    echo
    echo "| 確認 | 結果 |"
    echo "| --- | --- |"
    size_row "$size"
    cut -f2 "$record" | sed 's/|/\\|/g; s/.*/| & | ✅ 通った |/'
    for item in "$@"; do
        echo "| ${item//|/\\|} | ⬜ 未検証 |"
    done
} >| "$body"

echo "$body"
