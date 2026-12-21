#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"
source "$(dirname "$0")/../support/hook_fixtures.sh"
stop="この編集に当たる決まりを、この会話でまだ読んでいない"

swift_rules=(code-comments.md code-design.md swift-core.md swift-layout.md swift-ui.md)
docs_rules=(docs-core.md docs-app.md docs-human.md)

compact_mark() {
    jq -nc '{type: "system", subtype: "compact_boundary", timestamp: "2099-01-01T00:00:00.000Z"}'
}

auto_loaded() {
    jq -nc --arg dir "$HOME/.claude/rules" '{type: "attachment", attachment: {type: "instructions", files: ($ARGS.positional | map({path: ($dir + "/" + .)}))}}' --args "$@"
}

log="$work/t.jsonl"
: >"$log"
run rules-require-read 2 "rules: 読まずに Swift を編集すると止まる" "$(edit s1 main "$log" "$swift")" "$stop"
for name in "${swift_rules[@]}"; do read_rule s1 main "$name"; done
run rules-require-read 0 "rules: Read した後は通る" "$(edit s1 main "$log" "$swift")"
compact_mark >>"$log"
run rules-require-read 2 "rules: 読んだ後に圧縮があれば、また止まる" "$(edit s1 main "$log" "$swift")" "$stop"
auto_loaded "${swift_rules[@]}" >>"$log"
run rules-require-read 0 "rules: 圧縮の後に自動で読み込まれた印があれば通る" "$(edit s1 main "$log" "$swift")"
run rules-require-read 2 "rules: まだ無いフォルダへの編集も止める" "$(edit s4 main "$work/none.jsonl" "$app/ios/Features/New/Deep/NewView.swift")" "$stop"
run rules-require-read 0 "rules: 当たる rules が無いファイルは止めない" "$(edit s1 main "$log" "$app/data.json")"
echo '# メモ' >"$work/memo.md"
run rules-require-read 0 "rules: git の外のファイル（メモリ・プラン）は止めない" "$(edit s1 main "$log" "$work/memo.md")"
: >"$work/empty.jsonl"
for name in "${swift_rules[@]}"; do read_rule s3 main "$name" & done
wait
run rules-require-read 0 "rules: 同時に Read しても取りこぼさない" "$(edit s3 main "$work/empty.jsonl" "$swift")"
fresh="$work/t2.jsonl"
: >"$fresh"
for name in "${docs_rules[@]}"; do read_rule s2 main "$name"; done
run rules-require-read 2 "rules: サブエージェントは親の記録を使わない" "$(edit s2 a1 "$fresh" "$app/docs/overview.md")" "$stop"
for name in "${docs_rules[@]}"; do read_rule s2 a1 "$name"; done
run rules-require-read 0 "rules: サブエージェントが自分で読めば通る" "$(edit s2 a1 "$fresh" "$app/docs/overview.md")"
CC_HOOKS_OFF="pr-gate rules-require-read" run rules-require-read 0 "rules: CC_HOOKS_OFF に名前があれば止めない" "$(edit s9 main "$fresh" "$swift")"
CC_HOOKS_OFF="rules-require-read-x" run rules-require-read 2 "rules: CC_HOOKS_OFF の名前は全体で比べる" "$(edit s9 main "$fresh" "$swift")" "$stop"
CC_HOOKS_OFF="rules-require-read,pr-gate" run rules-require-read 0 "rules: CC_HOOKS_OFF はカンマで区切ってもよい" "$(edit s9 main "$fresh" "$swift")"
run rules-require-read 0 "rules: 壊れた入力では止めない" "not json"
odd="$work/odd.jsonl"
printf '%s\n' '{"type":"x","note":"instructions","attachment":"/rules/"}' '{"type":"attachment","attachment":{"type":"instructions","files":["/rules/x.md"]}}' >"$odd"
run rules-require-read 2 "rules: 記録の attachment が辞書でなくても落ちずに止める" "$(edit s8 main "$odd" "$swift")" "$stop"
run hooks-runner 1 "run.sh: hooks/ に無い名前は NG で止める" "{}" "フックが無い: "
off=$' x1,x2\tx3\nx4 ,, x5,'
out=$(echo '{}' | CC_HOOKS_OFF="$off" bash "$hooks" rules-require-read 2>&1)
match "rules: run.sh は CC_HOOKS_OFF を空白・カンマ・タブ・改行で名前に分ける" "$out" "*hooks/ に無い名前がある: x1 x2 x3 x4 x5"
out=$(echo '{}' | CC_HOOKS_OFF="" bash "$hooks" rules-require-read 2>&1)
match "rules: CC_HOOKS_OFF が空なら、警告を出さない" "$out" ""
mkdir "$work/probe"
cp "$hooks" "$work/probe/run.sh"
cat >"$work/probe/probe.py" <<PY
import sys
sys.path.insert(0, "$root/lib")
from hook_io import hook_off
print(" ".join(name for name in ["x", "x1", "x2", "x3", "x4", "x5", "x6", "x1,x2", "x4 "] if hook_off(name)))
PY
out=$(CC_HOOKS_OFF="$off"$'\r'x6 bash "$work/probe/run.sh" probe 2>/dev/null)
match "rules: hook_io の hook_off は run.sh が分けた名前の並びを使い、\\r も区切る" "$out" "x1 x2 x3 x4 x5 x6"
printf 'import sys\nprint("a", sys.stdin.read())\n' >"$work/probe/all-a.py"
printf 'import sys\nprint("b", sys.stdin.read())\nsys.exit(2)\n' >"$work/probe/all-b.py"
printf 'import sys\nprint("c", sys.stdin.read())\nsys.exit(1)\n' >"$work/probe/all-c.py"
out=$(echo 'in' | bash "$work/probe/run.sh" --all all-a all-b all-c 2>&1; echo "exit $?")
match "run.sh: --all は同じ入力を名前の順に渡し、最大の終了コードで終わる" "$out" $'a in\nb in\nc in\nexit 2'
out=$(echo 'in' | CC_HOOKS_OFF="all-b" bash "$work/probe/run.sh" --all all-a all-b all-c 2>&1; echo "exit $?")
match "run.sh: --all は CC_HOOKS_OFF の名前を飛ばす" "$out" $'a in\nc in\nexit 1'
out=$(echo 'in' | bash "$work/probe/run.sh" --all all-a none 2>&1; echo "exit $?")
match "run.sh: --all は無い名前を NG にして、残りを走らせる" "$out" "*a in*NG フックが無い: *none.py*exit 1"
out=$(echo 'in' | bash "$work/probe/run.sh" --all 2>&1; echo "exit $?")
match "run.sh: --all に名前が無ければ NG" "$out" "NG --all にはフックの名前が要る"$'\nexit 1'

inc="$work/inc.jsonl"
: >"$inc"
for name in "${swift_rules[@]}"; do read_rule s5 main "$name"; done
run rules-require-read 0 "rules: 記録が空でも読んだ rules で通る" "$(edit s5 main "$inc" "$swift")"
printf '{"type":"x","note":"a\xe2\x80\xa8b"}\n' >>"$inc"
run rules-require-read 0 "rules: 続きの行を足しても通る" "$(edit s5 main "$inc" "$swift")"
out=$(py_test "$inc" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
from transcripts import tail_lines
lines, end = tail_lines(sys.argv[2], 1_000_000)
print(len(lines), end == os.path.getsize(sys.argv[2]))
EOF
)
match "rules: tail_lines は U+2028 で行を割らず、読み終えた位置を返す" "$out" "1 True"
compact_mark >>"$inc"
run rules-require-read 2 "rules: 前に調べた続きの圧縮の印でも、また止まる" "$(edit s5 main "$inc" "$swift")" "$stop"
out=$(py_test "$work/stale" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
import time
from hook_state import prepare_state
folder = sys.argv[2]
os.makedirs(folder + "/old")
for name, age in (("old/new", 0), ("old/dead", 100), ("alone", 100)):
    open(os.path.join(folder, name), "w").close()
    os.utime(os.path.join(folder, name), (time.time() - age, time.time() - age))
os.utime(folder + "/old", (time.time() - 100, time.time() - 100))
prepare_state(folder, 50)
print(sorted(os.listdir(folder + "/old")))
print(os.path.exists(folder + "/alone"))
open(folder + "/later", "w").close()
os.utime(folder + "/later", (time.time() - 100, time.time() - 100))
prepare_state(folder, 50)
print(os.path.exists(folder + "/later"))
EOF
)
match "rules: 古いフォルダの中の新しい記録だけを残す" "$(nth 1 "$out")" "\['new'\]"
match "rules: 古い単独のファイルを消す" "$(nth 2 "$out")" "False"
match "rules: 掃除は 1 時間に 1 回にする" "$(nth 3 "$out")" "True"

out=$(py_test "$work" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
import datetime
import hook_state
import time
import transcripts

work = sys.argv[2]
print(hook_state.safe_name("a/b c.d-e_f"))
print(os.path.basename(hook_state.state_folder("x")))
old = os.path.join(work, "stale-file")
open(old, "w").close()
os.utime(old, (time.time() - 100, time.time() - 100))
print(hook_state.is_stale(old, 50), hook_state.is_stale(old, 500))
hook_state.remove_stale(os.path.join(work, "no-such-folder"), 1)
print("missing folder ok")

print(repr(transcripts.parse_entry("not json")), repr(transcripts.parse_entry("[1]")), transcripts.parse_entry('{"a": 1}'))
log = os.path.join(work, "t.jsonl")
with open(log, "w", encoding="utf-8") as file:
    file.write('{"n": 1}\nbroken\n{"n": 2}\n{"n": 3')
print([entry["n"] for entry in transcripts.entries(log)])
lines, end = transcripts.lines_after(log, 0)
print(len(lines), end)
lines, end = transcripts.lines_after(log, 9)
print(lines, end)
print(transcripts.repo_of("/nonexistent/path") == "")
sessions = os.path.join(work, "projects", "p")
os.makedirs(os.path.join(sessions, "s1", "subagents"))
open(os.path.join(sessions, "s1.jsonl"), "w").close()
open(os.path.join(sessions, "s1", "subagents", "a.jsonl"), "w").close()
start = datetime.datetime.now(transcripts.JST) - datetime.timedelta(days=1)
projects = os.path.join(work, "projects")
print(len(transcripts.sessions_since(projects, start)), len(transcripts.subagents_since(projects, start)), len(transcripts.subagents_of(os.path.join(sessions, "s1.jsonl"), start)))
print(len(transcripts.sessions_since(projects, start + datetime.timedelta(days=3))))
EOF
)
match "hook_state: 名前に使えない字を _ にする" "$(nth 1 "$out")" "a_b_c_d-e_f"
match "hook_state: 状態のフォルダの名前" "$(nth 2 "$out")" "claude-x"
match "hook_state: 古さを秒数で比べる" "$(nth 3 "$out")" "True False"
match "hook_state: 無いフォルダの掃除は落ちない" "$(nth 4 "$out")" "missing folder ok"
match "transcripts: 壊れた行と辞書でない行は None にする" "$(nth 5 "$out")" "None None {'a': 1}"
match "transcripts: 壊れた行を飛ばして読む" "$(nth 6 "$out")" "\[1, 2\]"
match "transcripts: 最初から読むと、行の数と終わりの位置を返す" "$(nth 7 "$out")" "3 25"
match "transcripts: 途中から読むと、残りの行と終わりの位置を返す" "$(nth 8 "$out")" "\['broken', '{\"n\": 2}'\] 25"
match "transcripts: 無いパスのリポジトリは空" "$(nth 9 "$out")" "True"
match "transcripts: 会話とサブエージェントの記録を数える" "$(nth 10 "$out")" "1 1 1"
match "transcripts: 開始が新しければ会話を数えない" "$(nth 11 "$out")" "0"

finish
