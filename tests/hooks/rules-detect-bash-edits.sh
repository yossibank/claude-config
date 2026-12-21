#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"
source "$(dirname "$0")/../support/hook_fixtures.sh"
stop="Bash でファイルを書き換えた"

pre_state() {
    run rules-detect-bash-edits 0 "bash: 前の状態を残す（$3）" "$(bash_call "$1" "$2")" "" pre
}

edit_case() {
    local id=$1 command=$2 change=$3 expect=$4 label=$5 setup=${6:-:} want=
    [[ $expect != 2 ]] || want=$stop
    git -C "$app" checkout -q -- .
    git -C "$app" clean -fdq
    eval "$setup"
    pre_state "$id" "$command" "$label"
    eval "$change"
    run rules-detect-bash-edits "$expect" "$label" "$(bash_call "$id" "$command")" "$want" post
}

mark_edit() {
    run rules-detect-bash-edits 0 "bash: Edit の印を残す" "$(edit s a "" "$app/docs/overview.md")" "" edit
}

change_then_mark_edit() {
    echo 'v' >>"$app/docs/overview.md"
    mark_edit
}

write_quiet() {
    echo "$tool" >"$app/docs/quiet.json"
}

no_id() {
    jq -cn --arg cwd "$app" --arg command "$1" '{session_id: "n", cwd: $cwd, tool_input: {command: $command}}'
}

run rules-detect-bash-edits 1 "bash: 知らないモードは止めずに知らせる" "$(bash_call t0 'ls')" "" before

edit_case t1 'sed -i' "printf '# 概要です\n' >\"\$app/docs/overview.md\"" 2 "bash: Bash で .md を書き換えると知らせて検査する"
edit_case t2 'git checkout' 'git -C "$app" checkout -q -- docs/overview.md' 0 "bash: git での変更は知らせない" "printf '# 概要です\\n' >\"\$app/docs/overview.md\""
edit_case t2b 'git checkout other -- docs/overview.md' "echo 'q' >>\"\$app/docs/overview.md\"" 2 "bash: git checkout で .md が変わったら検査する"
edit_case t2c 'git status' "echo 'q' >>\"\$app/docs/overview.md\"" 0 "bash: git status では検査しない"
edit_case t3 'ls' : 0 "bash: 何も変えなければ知らせない"
edit_case t4 'cd app && git status' "echo 'x' >>\"\$app/docs/overview.md\"" 0 "bash: cd と git だけのコマンドは知らせない"
edit_case t4b 'cd nothing && git status' "echo 'x2' >>\"\$app/docs/overview.md\"" 0 "bash: cd の先が無くても落ちずに、cd と git だけのコマンドは知らせない"
edit_case t5 'sed -i x && git add' "echo 'y' >>\"\$app/docs/overview.md\"" 2 "bash: git が混ざっても書き換えは知らせる"
edit_case t6 'sed -i' "echo 'z' >>\"\$app/docs/日本語.md\"" 2 "bash: 日本語の名前のファイルの書き換えも知らせる" "echo '# 日本語' >\"\$app/docs/日本語.md\""
edit_case t8 'git commit -m "a; sed -i"' "echo 'w' >>\"\$app/docs/overview.md\"" 0 "bash: 引用符の中の ; に引きずられず、git だけと数える"
edit_case t9 'sed -i' change_then_mark_edit 0 "bash: Bash の間に Edit で変えたファイルは数えない"
edit_case t10 'sed -i' "echo 'u' >>\"\$app/docs/overview.md\"" 2 "bash: Bash の前の Edit の印では、Bash の書き換えを見逃さない" mark_edit
edit_case t11 'gh pr view 1 > docs/overview.md' "echo 't' >>\"\$app/docs/overview.md\"" 2 "bash: git・gh でも、出力をファイルに書けば知らせる"
edit_case t12 'git status 2>/dev/null >&2' "echo 's' >>\"\$app/docs/overview.md\"" 0 "bash: /dev/null と fd への向け替えは書き込みと数えない"
edit_case t13 "git status > $work/redirect.log" "echo 'r' >>\"\$app/docs/overview.md\"" 0 "bash: 道具の出力を別の所に向けても、道具が変えたファイルは数えない"
for tool in make mint swiftformat pre-commit brew xcodebuild swift; do
    edit_case "tool-$tool" "$tool run" write_quiet 0 "bash: $tool の書き換えで検査が通れば黙る"
done

git -C "$app" checkout -q -- .
git -C "$app" clean -fdq
pre_state t7 'sed -i' "docs-check と rules-require-read を外す"
printf '# t\n\n```\nx\n```\n' >"$app/docs/off.md"
out=$(bash_call t7 'sed -i' | CC_HOOKS_OFF="docs-check,rules-require-read" bash "$hooks" rules-detect-bash-edits post 2>&1)
match "bash: CC_HOOKS_OFF で止めた検査は、Bash の書き換えの知らせに出ない" "$out" "*off.md*"
refute "bash: CC_HOOKS_OFF で止めた docs-check の指摘を、Bash の書き換えにかけない" grep -qE "言語を付ける|当たる決まり" <<<"$out"

git -C "$app" checkout -q -- .
git -C "$app" clean -fdq
pre_state t20 'make fmt' "make の書き換えの検査が NG"
printf '# t\n\n```\nx\n```\n' >"$app/docs/tool.md"
out=$(bash_call t20 'make fmt' | bash "$hooks" rules-detect-bash-edits post 2>&1)
match "bash: make の書き換えで検査が NG なら、終了コード 2 で NG の行を返す" "$?:$out" "2:*tool.md*"
refute "bash: make の書き換えで検査が NG なら、NG の行だけ返す" grep -qF "Edit・Write" <<<"$out"

run rules-detect-bash-edits 0 "bash: 読むだけのコマンドは、前の状態を残さない" "$(bash_call t30 'ls docs | head -3')" "" pre
refute "bash: 読むだけのコマンドは git status を走らせず、状態のファイルを作らない" test -e "$TMPDIR/claude-bash-edits/b-t30"
run rules-detect-bash-edits 0 "bash: tool_use_id が無くても前の状態を残す" "$(no_id 'sed -i a')" "" pre
run rules-detect-bash-edits 0 "bash: tool_use_id が無くても別のコマンドは別の状態にする" "$(no_id 'sed -i b')" "" pre
match "bash: tool_use_id が無い時は、コマンドごとに状態のファイルを分ける" "$(find "$TMPDIR/claude-bash-edits" -name 'n-*' | wc -l | tr -d ' ')" 2

finish
