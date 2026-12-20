#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"
source "$root/lib/git.sh"

export HOME="$work/home"
mkdir -p "$HOME"
scripts="$root/dotclaude/skills/pr-create/scripts"
repo="$work/repo"
clone_with_origin "$repo"

expect "NG 使い方" "classify-diff: 引数が足りなければ NG" bash "$scripts/classify-diff.sh" "$repo"
expect "差分が無い" "classify-diff: 差分が無ければ NG" bash "$scripts/classify-diff.sh" "$repo" origin/main
echo b >"$repo/日本語.md"
out=$(bash "$scripts/classify-diff.sh" "$repo" origin/main)
if [[ $out == "docs | 1 行"* ]]; then
    ok "classify-diff: 日本語の名前の文書だけなら docs"
else
    ng "classify-diff: 日本語の名前の文書だけなら docs" "$out"
fi
echo 'x' >"$repo/hooks.py"
out=$(bash "$scripts/classify-diff.sh" "$repo" origin/main)
if [[ $out == small* ]]; then
    ok "classify-diff: コードが混ざれば small"
else
    ng "classify-diff: コードが混ざれば small" "$out"
fi
rm -f "$repo/hooks.py" "$repo/日本語.md"
printf '\0\1' >"$repo/a.bin"
out=$(bash "$scripts/classify-diff.sh" "$repo" origin/main)
match "classify-diff: 行の無いファイルだけの差分も、差分が無いとしない" "$out" "small | 0 行*"
rm -f "$repo/a.bin"
seq 200 >"$repo/lines.txt"
match "classify-diff: 200 行ちょうどは small" "$(bash "$scripts/classify-diff.sh" "$repo" origin/main)" "small | 200 行*"
seq 201 >"$repo/lines.txt"
match "classify-diff: 201 行は large" "$(bash "$scripts/classify-diff.sh" "$repo" origin/main)" "large | 201 行*"
rm -f "$repo/lines.txt"
mkdir -p "$repo/db/migrations" "$repo/App.xcodeproj" "$repo/sub/fixtures" "$repo/settings"
for risky in db/migrations/1.swift query.sql App.xcodeproj/project.pbxproj Package.resolved sub/fixtures/a.json settings/settings.local.json Schema.swift; do
    echo x >"$repo/$risky"
    match "classify-diff: $risky に触れたら large で、触れた所に出す" "$(bash "$scripts/classify-diff.sh" "$repo" origin/main)" "large | 1 行*触れた所: $risky"
    rm -f "$repo/$risky"
done
echo x >"$repo/notes.txt"
match "classify-diff: 普通のコードは触れた所を出さない" "$(bash "$scripts/classify-diff.sh" "$repo" origin/main)" "small | 1 行 | 確認: *レビュー: reviewer（sonnet）"
rm -rf "$repo/notes.txt" "$repo/db" "$repo/App.xcodeproj" "$repo/sub" "$repo/settings"
expect "NG nope との分かれ目が見つからない" "classify-diff: base が無ければ NG" bash "$scripts/classify-diff.sh" "$repo" nope
expect "NG nope との分かれ目が見つからない" "write-body: base が無ければ NG" bash "$scripts/write-body.sh" "$repo" nope

mkdir -p "$work/silent/dotclaude/skills" "$work/silent/lib"
cp -R "$root/dotclaude/skills/pr-create" "$work/silent/dotclaude/skills/"
cp -R "$root/lib/." "$work/silent/lib/"
printf '#!/bin/bash\nexit 1\n' >"$work/silent/dotclaude/skills/pr-create/scripts/run-check.sh"
echo b >"$repo/a|b.md"
echo b >"$repo/日本語.md"
expect "NG run-check.sh --status が失敗した" "write-body: run-check.sh が NG を出さずに落ちても NG を出す" bash "$work/silent/dotclaude/skills/pr-create/scripts/write-body.sh" "$repo" origin/main
expect "確認が無い" "write-body: 確認が無ければ本文を作らない" bash "$scripts/write-body.sh" "$repo" origin/main
bash "$scripts/run-check.sh" "$repo" true true >/dev/null
expect OK "write-body: 確認が通れば本文を作る" bash "$scripts/write-body.sh" "$repo" origin/main "画面"
pr_body=$(git_file "$repo" pr-body.txt)
check "write-body: 通った確認に ✅ を付ける" grep -qF '| true | ✅ 通った |' "$pr_body"
check "write-body: 差分の重さを、色と行数とレビューで出す" grep -qF '| 差分の重さ | ⚪ docs・2 行。レビュー: 自分で見る |' "$pr_body"
check "write-body: 未検証の項目に ⬜ を付ける" grep -qF '| 画面 | ⬜ 未検証 |' "$pr_body"
check "write-body: 変えたファイルを表の行にし、| を逃がす" grep -qF '| `a\|b.md` | |' "$pr_body"
check "write-body: 日本語の名前のファイルを、引用符と 8 進の表記にせずに出す" grep -qF '| `日本語.md` | |' "$pr_body"
printf 'make verify\n' >"$(git_file "$repo" pr-required)"
expect OK "write-body: 古い要る確認の記録は、差分を分けてから見る" bash "$scripts/write-body.sh" "$repo" origin/main "画面"
echo c >>"$repo/a.md"
expect "確認の後に変更がある" "write-body: 確認の後に変えたら止まる" bash "$scripts/write-body.sh" "$repo" origin/main
git -C "$repo" checkout -q -- a.md
rm -f "$repo/a|b.md" "$repo/日本語.md"
bash "$scripts/run-check.sh" "$repo" true true >/dev/null
expect "差分が無い" "write-body: 差分が無ければ本文を作らずに NG" bash "$scripts/write-body.sh" "$repo" origin/main
echo 'x' >"$repo/a.swift"
bash "$scripts/run-check.sh" "$repo" true true >/dev/null
bash "$scripts/write-body.sh" "$repo" origin/main >/dev/null
check "write-body: コードの差分は 🟡 small" grep -qF '| 差分の重さ | 🟡 small・1 行。' "$pr_body"
mkdir -p "$repo/hooks"
mv "$repo/a.swift" "$repo/hooks/a.py"
bash "$scripts/run-check.sh" "$repo" true true >/dev/null
bash "$scripts/write-body.sh" "$repo" origin/main >/dev/null
check "write-body: 触れた所が出る差分も、🔴 large の行を出す" grep -qF '| 差分の重さ | 🔴 large・1 行。' "$pr_body"
rm -rf "$repo/hooks"

lock="$(git_file "$repo" pr-checks).lock"
mkdir "$lock"
touch -t 202001010000 "$lock"
expect OK "run-check: 古いロックは外して進む" bash "$scripts/run-check.sh" "$repo" stale true
check "run-check: 終わったらロックを残さない" test ! -d "$lock"
expect "確認の間にワークツリーが変わった" "run-check: 確認の間にワークツリーが変われば NG" bash "$scripts/run-check.sh" "$repo" touchy sh -c 'echo x >changed.txt'
check "run-check: 確認の間に変わった記録を NG で残す" grep -q "^NG	touchy	" "$(git_file "$repo" pr-checks)"
rm -f "$repo/changed.txt"
bash "$scripts/run-check.sh" "$repo" --drop touchy >/dev/null

required=$(git_file "$repo" pr-required)
checks=$(git_file "$repo" pr-checks)
printf 'verify:\n\ttrue\n' >"$repo/Makefile"
bash "$scripts/classify-diff.sh" "$repo" origin/main >/dev/null
check "classify-diff: make の目標の確認は、要る確認として記録する" test "$(cat "$required")" == "make verify"
rm -f "$checks"
bash "$scripts/run-check.sh" "$repo" lint true >/dev/null
expect "NG 要る確認を通していない: make verify" "run-check: 要る確認を通さずに別の確認だけ通しても --status は NG" bash "$scripts/run-check.sh" "$repo" --status
bash "$scripts/run-check.sh" "$repo" verify make verify >/dev/null
expect OK "run-check: 要る確認を通せば --status は通る" bash "$scripts/run-check.sh" "$repo" --status
rm -f "$checks"
state=$(bash "$scripts/hash-state.sh" "$repo")
printf 'OK\tverify\t%s\n' "$state" >"$checks"
expect "NG 要る確認を通していない" "run-check: 4 列目の無い古い行は要る確認と数えない" bash "$scripts/run-check.sh" "$repo" --status
rm -f "$checks"
rm -f "$repo/Makefile"
docs_repo="$work/docs-repo"
clone_with_origin "$docs_repo"
printf 'verify-docs:\n\ttrue\n' >"$docs_repo/Makefile"
commit "$docs_repo" makefile
git -C "$docs_repo" push -q origin main
echo b >>"$docs_repo/a.md"
bash "$scripts/classify-diff.sh" "$docs_repo" origin/main >/dev/null
check "classify-diff: docs の差分は make verify-docs を要る確認にする" test "$(cat "$(git_file "$docs_repo" pr-required)")" == "make verify-docs"
check "classify-diff: 消す前に要る確認の記録がある" test -e "$required"
echo b >"$repo/b.md"
bash "$scripts/classify-diff.sh" "$repo" origin/main >/dev/null
check "classify-diff: make の目標でなければ要る確認の記録を消す" test ! -e "$required"
rm -f "$repo/b.md" "$checks"

route="$scripts/route-pr.sh"
echo body >"$work/body.txt"
fake_gh 'echo "o n ${GH_PERMISSION:-WRITE}"'
expect "NG 使い方" "route-pr: 引数が足りなければ NG" bash "$route" "$repo" main title
out=$(bash "$route" "$repo" main title "$work/body.txt")
check "route-pr: 書き込める時は gh で作る" test "$out" == gh
out=$(GH_PERMISSION=READ bash "$route" "$repo" main title "$work/body.txt")
check "route-pr: 読むだけの時は compare の URL を出す" test "$out" == "compare https://github.com/o/n/compare/main...main?expand=1&title=title&body=body%0A"
expect "NG 本文のファイルが無い" "route-pr: 本文のファイルが無ければ NG" bash "$route" "$repo" main title "$work/none.txt"
git -C "$repo" checkout -q --detach
expect "detached HEAD" "route-pr: ブランチが無ければ NG" bash "$route" "$repo" main title "$work/body.txt"
git -C "$repo" checkout -q -
printf 'あ%.0s' $(seq 1 1000) >"$work/long.txt"
out=$(GH_PERMISSION=READ bash "$route" "$repo" main title "$work/long.txt" 2>/dev/null)
check "route-pr: 本文が長ければ URL に入れない" test "$out" == "compare https://github.com/o/n/compare/main...main?expand=1&title=title"

head -c 5983 /dev/zero | tr '\0' a >"$work/limit.txt"
out=$(GH_PERMISSION=READ bash "$route" "$repo" main title "$work/limit.txt" 2>/dev/null)
check "route-pr: 6000 字ちょうどの URL に本文が入る" grep -qF "&body=$(cat "$work/limit.txt")" <<<"$out"
head -c 5984 /dev/zero | tr '\0' a >"$work/over.txt"
out=$(GH_PERMISSION=READ bash "$route" "$repo" main title "$work/over.txt" 2>/dev/null)
check "route-pr: 6001 字なら本文を URL に入れない" test "$out" == "compare https://github.com/o/n/compare/main...main?expand=1&title=title"

create="$scripts/create-worktree.sh"
expect "NG 使い方" "create-worktree: 引数が足りなければ NG" bash "$create" "$repo"
expect "形ではない" "create-worktree: 形の違うブランチ名は NG" bash "$create" "$repo" Feature/X
expect OK "create-worktree: ワークツリーを作る" bash "$create" "$repo" feat/new-thing
check "create-worktree: ~/.claude/worktrees の下に置く" test -d "$HOME/.claude/worktrees/repo/feat-new-thing"
check "create-worktree: origin の既定のブランチから切る" test "$(git -C "$HOME/.claude/worktrees/repo/feat-new-thing" rev-parse HEAD)" == "$(git -C "$repo" rev-parse origin/main)"
git init -q --bare -b develop "$work/develop.git"
git -C "$repo" push -q "$work/develop.git" HEAD:refs/heads/develop
git init -q "$work/develop"
git -C "$work/develop" remote add origin "$work/develop.git"
git -C "$work/develop" fetch -q origin
expect OK "create-worktree: origin/HEAD が無くても、origin の既定のブランチを読んで切る" bash "$create" "$work/develop" feat/from-develop
check "create-worktree: 既定のブランチが develop なら develop から切る" test "$(git -C "$HOME/.claude/worktrees/develop/feat-from-develop" rev-parse HEAD)" == "$(git -C "$work/develop" rev-parse origin/develop)"

expect "行き先が既にある" "create-worktree: ワークツリーの行き先が既にあれば NG" bash "$create" "$repo" feat/new-thing
git -C "$repo" branch -q feat/taken
expect "ワークツリーを作れない" "create-worktree: ブランチが既にあれば、ワークツリーを作れずに NG" bash "$create" "$repo" feat/taken
git clone -q "$work/repo.git" "$work/nofetch" 2>/dev/null
git -C "$work/nofetch" remote set-url origin "$work/nowhere.git"
expect "origin から fetch できない" "create-worktree: fetch できなければ NG" bash "$create" "$work/nofetch" feat/offline
check "create-worktree: fetch できなければワークツリーを作らない" test ! -e "$HOME/.claude/worktrees/nofetch/feat-offline"

expect "NG 使い方" "run-check: 引数が足りなければ NG" bash "$scripts/run-check.sh" "$repo"
expect "NG 確認のコマンドを渡す" "run-check: コマンドが無ければ NG" bash "$scripts/run-check.sh" "$repo" lint
expect "NG 外す確認の名前を渡す" "run-check: --drop に名前が無ければ NG" bash "$scripts/run-check.sh" "$repo" --drop
rm -f "$(git_file "$repo" pr-checks)"
expect "NG run-check.sh で通した確認が無い" "run-check: 記録が無ければ --status は NG" bash "$scripts/run-check.sh" "$repo" --status
expect "NG 使い方" "hash-state: 引数が無ければ NG" bash "$scripts/hash-state.sh"

mkdir "$work/slowsleep"
printf '#!/bin/bash\necho x >>"%s/slept"\n[[ ! -f "%s/release" ]] || [[ $(wc -l <"%s/slept") -lt 99 ]] || rmdir "%s"\n' "$work" "$work" "$work" "$lock" >"$work/slowsleep/sleep"
chmod +x "$work/slowsleep/sleep"
mkdir "$lock"
: >"$work/slept"
out=$(PATH="$work/slowsleep:$PATH" bash "$scripts/run-check.sh" "$repo" held true 2>&1)
match "run-check: ロックが外れなければ、99 回待って NG にする" "$out" "*NG 確認の記録のロックが外れない*"
match "run-check: ロックを待つ回数は 99 回までにする" "$(wc -l <"$work/slept" | tr -d ' ')" "99"
: >"$work/slept"
touch "$work/release"
mkdir "$lock" 2>/dev/null || true
out=$(PATH="$work/slowsleep:$PATH" bash "$scripts/run-check.sh" "$repo" held true 2>&1)
match "run-check: 99 回待った後にロックが外れれば、100 回目で通す" "$out" "OK held"
check "run-check: 待った後もロックを残さない" test ! -d "$lock"
rm -f "$work/release"

finish
