#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"
source "$(dirname "$0")/../support/hook_fixtures.sh"

collect="$root/dotclaude/skills/config-learn/scripts/collect-corrections.py"
: >"$work/empty.jsonl"

expect "NG 使い方" "collect-corrections: 月が無ければ NG" python3 -I "$collect"

blocked_rules=$(edit s9 main "$work/empty.jsonl" "$swift" | bash "$hooks" rules-require-read 2>&1)
bash_call t9 'sed -i x' | bash "$hooks" rules-detect-bash-edits pre
echo '# 変更' >>"$app/docs/overview.md"
blocked_bash=$(bash_call t9 'sed -i x' | bash "$hooks" rules-detect-bash-edits post 2>&1)
blocked_pr=$(bash_call t10 'git push' | bash "$hooks" pr-gate 2>&1)
projects="$work/home/.claude/projects"
mkdir -p "$projects/demo"
python3 -I - "$projects/demo/s.jsonl" "$work" "$swift" "$app" "$blocked_rules" "$blocked_bash" "$blocked_pr" <<'EOF'
import json, sys
path, cwd, swift, app, rules, bash, pr = sys.argv[1:]
stamp = "2026-10-01T00:00:00.000Z"


def use(id, name, tool_input, where=cwd):
    return {"type": "assistant", "timestamp": stamp, "cwd": where, "message": {"content": [{"type": "tool_use", "id": id, "name": name, "input": tool_input}]}}


def result(id, text):
    return {"type": "user", "timestamp": stamp, "cwd": cwd, "message": {"content": [{"type": "tool_result", "tool_use_id": id, "is_error": True, "content": text}]}}


rows = [
    use("e1", "Edit", {"file_path": swift}),
    result("e1", "PreToolUse:Edit hook error: " + rules),
    use("b1", "Bash", {"command": "sed -i x docs/overview.md"}, app),
    {"type": "attachment", "timestamp": stamp, "cwd": app, "attachment": {"type": "hook_blocking_error", "toolUseID": "b1", "blockingError": {"blockingError": "[hook] " + bash}}},
    use("p1", "Bash", {"command": f"git -C {app} push"}),
    result("p1", "PreToolUse:Bash hook error: " + pr),
    result("g1", "Exit code 2\n" + app + "/hooks/x.py:1: " + rules),
    {"type": "user", "timestamp": "壊れた", "cwd": cwd, "message": {"content": "x"}},
]
text = "".join(json.dumps(row, ensure_ascii=False) + "\n" for row in rows)
open(path, "w").write(text + text)
EOF
touch -t 202610150000 "$projects/demo/s.jsonl"
report=$(CC_PROJECTS_DIR="$projects" python3 -I "$collect" 2026-10)
if grep -q '^| app | 1 | 1 | 1 | 1 |$' <<<"$report"; then
    ok "collect-corrections: 3 つのフックが止めた回数を数える"
else
    ng "collect-corrections: 3 つのフックが止めた回数を数える" "$(grep "^|" <<<"$report")"
fi

memory_home="$work/memory-home"
mkdir -p "$memory_home/Applications/My_App"
key=$(sed 's/[^A-Za-z0-9]/-/g' <<<"$memory_home/Applications/My_App")
mkdir -p "$projects/$key/memory" "$projects/${key}--claude-worktrees-x/memory" "$projects/-other/memory"
printf -- '---\nname: a\ndescription: 本体の説明\nmetadata:\n  node_type: memory\n  type: feedback\n---\n' >"$projects/$key/memory/a.md"
printf -- '---\nname: b\ndescription: ワークツリーの説明\ntype: feedback\n---\n' >"$projects/${key}--claude-worktrees-x/memory/b.md"
printf -- '---\nname: c\ndescription: 対象外\ntype: feedback\n---\n' >"$projects/-other/memory/c.md"
ln -s "$work/none.md" "$projects/$key/memory/broken.md"
report=$(HOME="$memory_home" CC_PROJECTS_DIR="$projects" python3 -I "$collect" 2026-10)
check "collect-corrections: 読めないメモリは飛ばして、ほかを拾う" grep -qF -- "- My_App／a.md：本体の説明" <<<"$report"
check "collect-corrections: _ や . を含むフォルダのメモリを、元の名前で拾う" grep -qF -- "- My_App／a.md：本体の説明" <<<"$report"
check "collect-corrections: ワークツリーのメモリも、元のリポジトリの名前で拾う" grep -qF -- "- My_App／b.md：ワークツリーの説明" <<<"$report"
refute "collect-corrections: Applications の外のメモリは拾わない" grep -q "対象外" <<<"$report"

checked=$(py_test "$collect" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])

module = load_module(sys.argv[2])
quoted = module.GIT_C.search('git -C "/a b/repo" status')
print("quoted", next(group for group in quoted.groups() if group))
print("null", repr(module.correction_of({"type": "user", "message": None})))
tally = module.Tally()
for uuid in ("u1", "u2"):
    module.count_blocks({"cwd": None, "uuid": uuid}, [(None, "rules")], tally)
print("blocked", sum(row["rules"] for row in tally.stats.values()))
module.count_broken({"cwd": None, "attachment": {"type": "hook_non_blocking_error", "stderr": None}}, tally)
print("broken survived")
EOF
)
check "collect-corrections: -C の値の空白を引用符で受ける" grep -qx 'quoted /a b/repo' <<<"$checked"
check "collect-corrections: message が null でも落ちない" grep -qx "null ''" <<<"$checked"
check "collect-corrections: cwd が null の止めは、落ちずにどこにも数えない" grep -qx 'blocked 0' <<<"$checked"
check "collect-corrections: stderr が null の壊れたフックでも落ちない" grep -qx 'broken survived' <<<"$checked"

finish
