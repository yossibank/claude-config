#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"

base="$work/base"

prepare_base() {
    mkdir -p "$base" &&
        (cd "$root" && git ls-files -z -c | rsync -a --from0 --files-from=- ./ "$base/") &&
        git -C "$base" init -q &&
        git -C "$base" add -A &&
        git -C "$base" commit -q -m base
}

if ! prepare_base; then
    ng "config-audit: 検査する写しを作れなかった"
    finish
fi

reset_base() {
    git -C "$base" reset -q --hard
    git -C "$base" clean -fdxq
}

replace() {
    replace_text "$1" "$1" "$2" "$3"
}

add_ledger_row() {
    local file=$1 tmp
    tmp=$(mktemp "$work/tmp.XXXXXX")
    ROW=$2 awk '{ print } $0 == "## 📝 残っている改善" { print ""; print ENVIRON["ROW"] }' "$file" >|"$tmp" && mv "$tmp" "$file"
}

audit_matches() {
    local want=$1 out=$2
    if [[ $want == OK ]]; then
        [[ $out == "OK config-audit" ]]
    else
        grep -qF -- "$want" <<<"$out"
    fi
}

expect_audit() {
    local want=$1 label=$2 out status=0
    shift 2
    git -C "$base" add -A
    out=$(python3 -I "$base/bin/config-audit.py" "$@") || status=$?
    if [[ $want == OK && $status != 0 ]] || [[ $want != OK && $status != 1 ]]; then
        ng "config-audit: ${label}: 終了コードが ${status}（OK は 0、NG は 1）" "$out"
    elif audit_matches "$want" "$out"; then
        ok "config-audit: $label"
    else
        ng "config-audit: ${label}: 期待は「${want}」" "$out"
    fi
}

reset_base
expect_audit OK "今の中身は通る"

reset_base
touch "$base/dotclaude/skills/.DS_Store"
expect_audit OK "追跡していない .DS_Store は数えない"

reset_base
printf 'if then\n' >"$base/dotclaude/skills/ui-record/scripts/broken.sh"
expect_audit "bash -n が通らない" "構文の壊れた .sh" shell-scripts

reset_base
printf 'echo "x $name%s"\n' '。' >>"$base/dotclaude/skills/ui-record/scripts/record-video.sh"
expect_audit "変数の直後に全角" "変数の直後の全角" shell-scripts

reset_base
printf '\n```text\n[x](nothing.md)\n```\n' >>"$base/docs/config/testing.md"
expect_audit OK "コードの囲みの中のリンクは見ない"

reset_base
printf '\n[x](nothing.md)\n' >>"$base/docs/config/testing.md"
expect_audit "リンク先が無い: nothing.md" "文中のリンク先が無い" links

reset_base
printf '\n`${CLAUDE_SKILL_DIR}/scripts/nothing.sh`\n' >>"$base/dotclaude/skills/ui-record/SKILL.md"
expect_audit "参照先が無い: scripts/nothing.sh" "無いスクリプトへの参照" skill-references

reset_base
rm -f "$base/dotclaude/skills/pr-create/scripts/route-pr.sh"
expect_audit "参照先が無い: scripts/route-pr.sh" "別名（<S>）で書いた参照の先が無い" skill-references

reset_base
printf '\n[x](nowhere.md)\n' >>"$base/dotclaude/skills/ui-record/SKILL.md"
expect_audit "リンク先が無い: nowhere.md" "壊れたリンク" links

reset_base
replace "$base/docs/config/development.md" '[接頭語の表](#接頭語の表)' '[接頭語の表](#無い表)'
expect_audit "リンク先の見出しが無い: #無い表" "壊れた見出しへのリンク" anchors

reset_base
replace "$base/docs/usage/skills.md" 'docsPolish["docs-polish"]' 'polish["文書の手入れ"]'
expect_audit "スキルを使う順の図に載っていない: docs-polish" "skills.md のスキルの図に無いスキル" readme-flow

reset_base
printf '\n作業場所で確かめる。\n' >>"$base/dotclaude/skills/ui-record/SKILL.md"
expect_audit "「作業場所」ではなく「ワークツリー」と書く" "そろえる語の表の使わない語" terms

reset_base
replace "$base/dotclaude/skills/ctx-report/SKILL.md" '1. `count-tokens.py` で表を出す。' '`count-tokens.py` で表を出す。'
expect_audit "dotclaude/skills/ctx-report/SKILL.md:1: 「手順」は番号付きの箇条書きで書く" "番号の無い手順" skill-steps

reset_base
replace "$base/dotclaude/skills/ui-record/scripts/tile-frames.sh" 'set -euo pipefail' 'set -uo pipefail'
expect_audit "2 行目を set -euo pipefail にする" "-e の無いスキルのスクリプト" shell-scripts

reset_base
printf "python3 -I -c 'print(1)'\n" >>"$base/dotclaude/skills/ui-record/scripts/tile-frames.sh"
expect_audit "bash の中に Python を書かない" "bash の中の Python" shell-scripts

reset_base
printf 'echo "$HOME/.claude/worktrees"\n' >>"$base/dotclaude/skills/ui-record/scripts/tile-frames.sh"
expect_audit "ワークツリーの置き場所は lib の" "ワークツリーの置き場所の直書き" worktree-literals

reset_base
printf '\n\ndef broken():\n    assert True\n' >>"$base/lib/dates.py"
expect_audit "assert は python -O で消え" "assert" python-scripts

reset_base
replace "$base/dotclaude/settings.json" '"Edit|Write"' '"Edit"'
expect_audit "編集の matcher は hook_io の FILE_EDIT_TOOLS と同じ" "編集の道具が欠けた matcher" settings

reset_base
replace "$base/dotclaude/settings.json" 'hooks/run.sh\" ctx-limit-read' 'hooks/ctx-limit-read.py\"'
expect_audit "フックを hooks/run.sh で呼んでいない" "run.sh を通さないフック" settings

reset_base
replace "$base/dotclaude/settings.json" 'hooks/run.sh\" ctx-limit-read' 'hooks/run.sh\" nothing-here'
expect_audit "フックのファイルが無い: hooks/nothing-here.py" "settings にあるフックのファイルが無い" settings

reset_base
replace "$base/dotclaude/settings.json" '"Edit|Write"' '"Edit|Write|Bash"'
expect_audit "編集の matcher は hook_io の FILE_EDIT_TOOLS と同じ" "編集の道具に別の道具が混ざる matcher" settings

reset_base
replace "$base/dotclaude/skills/pr-prune/SKILL.md" 'name: pr-prune' 'name: pr-other'
expect_audit "dotclaude/skills/pr-prune/SKILL.md:2: name がフォルダ名 pr-prune と違う: pr-other" "フォルダ名と違う name" skill-fields

reset_base
replace "$base/dotclaude/skills/pr-prune/SKILL.md" '使う。
argument-hint' '使う
argument-hint'
expect_audit "dotclaude/skills/pr-prune/SKILL.md:3: description を「。」で終える" "「。」で終わらない description" skill-fields

reset_base
replace "$base/dotclaude/skills/pr-prune/SKILL.md" 'マージされた PR の反映と' "$(printf 'あ%.0s' $(seq 130))"
expect_audit "dotclaude/skills/pr-prune/SKILL.md:3: description が 120 字を超えている" "長すぎる description" skill-fields

reset_base
replace "$base/dotclaude/agents/tester.md" 'name: tester' 'name: other'
expect_audit "dotclaude/agents/tester.md:2: name がファイル名 tester と違う: other" "ファイル名と違うエージェントの name" agents

reset_base
replace "$base/dotclaude/agents/tester.md" 'model: sonnet
' ''
expect_audit "dotclaude/agents/tester.md:1: model が無い" "model の無いエージェント" agents

reset_base
replace "$base/dotclaude/rules/swift-core.md" 'paths:' 'globs:'
expect_audit "dotclaude/rules/swift-core.md:1: frontmatter に paths が無い" "paths の無い rules" rules

reset_base
echo 'print(1)' >"$base/dotclaude/hooks/post-tool-extra.py"
expect_audit "部品の文書の表に載っていない: dotclaude/hooks/post-tool-extra.py" "部品の文書に無いフック" component-table

reset_base
rm -f "$base/tests/hooks/swift-format.sh"
expect_audit "dotclaude/hooks/swift-format.py:1: テストが無い: tests/hooks/swift-format.sh" "テストの無いフック" test-pairs

reset_base
rm -f "$base/tests/bin/config-install.sh"
expect_audit "bin/config-install.sh:1: テストが無い: tests/bin/config-install.sh" "テストの無い bin のファイル" test-pairs

reset_base
rm -f "$base/tests/skills/ui-record.sh"
expect_audit "dotclaude/skills/ui-record/SKILL.md:1: テストが無い: tests/skills/ui-record.sh" "テストの無い、スクリプトを持つスキル" test-pairs

reset_base
printf '#!/bin/bash\n' >"$base/tests/hooks/nothing.sh"
expect_audit "tests/hooks/nothing.sh:1: テストの対象が無い" "対象の無いテスト" test-pairs

reset_base
printf '#!/bin/bash\n' >"$base/tests/skills/swift-format.sh"
expect_audit "tests/skills/swift-format.sh:1: テストの対象が無い" "種類の違うフォルダに置いたテスト" test-pairs

reset_base
printf '#!/bin/bash\n' >"$base/tests/hooks/run.sh"
expect_audit "tests/hooks/run.sh:1: テストの対象が無い" "hooks/run.sh はテストの対象にしない" test-pairs

reset_base
replace "$base/dotclaude/skills/pr-prune/SKILL.md" 'allowed-tools: Bash(${CLAUDE_SKILL_DIR}/scripts/prune-merged.sh *)' 'allowed-tools: Bash(git status *)'
expect_audit "allowed-tools で許可していない: scripts/prune-merged.sh" "許可していないスクリプト" skill-references

reset_base
replace "$base/dotclaude/skills/pr-prune/SKILL.md" '
${CLAUDE_SKILL_DIR}/scripts/prune-merged.sh <' '
bash ${CLAUDE_SKILL_DIR}/scripts/prune-merged.sh <'
expect_audit "allowed-tools で許可していない: bash scripts/prune-merged.sh" "bash を付けた呼び方が許可と合わない" skill-references

reset_base
replace "$base/dotclaude/skills/store-release/SKILL.md" 'Bash(${CLAUDE_SKILL_DIR}/scripts/take-screenshot.sh *)' 'Bash(${CLAUDE_SKILL_DIR}/scripts/*)'
expect_audit "外に出す操作が allowed-tools で自動で許可されている" "外に出す操作の自動の許可" skill-references

reset_base
cp "$base/dotclaude/skills/pr-create/scripts/hash-state.sh" "$base/dotclaude/skills/pr-fix/scripts/hash-state.sh"
expect_audit "dotclaude/skills/pr-fix/scripts/hash-state.sh:1: どこからも使われていない" "ほかのスキルの同じ名前で使われている扱いにしない" skill-unused

reset_base
printf '#!/bin/bash\necho "usage: orphan.sh"\n' >"$base/dotclaude/skills/ui-record/scripts/orphan.sh"
expect_audit "orphan.sh:1: どこからも使われていない" "自分の中の名前で使われている扱いにしない" skill-unused

reset_base
replace "$base/dotclaude/skills/config-learn/scripts/collect-corrections.py" 'if __name__ == "__main__":
    run_main(main)' 'run_main(main)'
expect_audit "collect-corrections.py:1: if __name__" "main の呼び出しを守っていない .py" python-scripts

reset_base
printf '\nfor x in []:\n    pass\n' >>"$base/dotclaude/hooks/ctx-limit-read.py"
expect_audit "読み込んだだけで処理が走る" "トップレベルで処理が走る .py" python-scripts

reset_base
replace "$base/dotclaude/skills/app-plan/scripts/search-apps.py" 'def main():' 'def main():
    sys.exit("使い方")'
expect_audit "sys.exit に文を渡すと" "sys.exit に文を渡す .py" python-scripts

reset_base
replace "$base/dotclaude/skills/app-plan/scripts/search-apps.py" 'def main():' 'month = sys.argv[1]


def main():'
expect_audit "search-apps.py:11: 読み込んだだけで処理が走る" "トップレベルで引数を読む .py" python-scripts

reset_base
replace "$base/dotclaude/skills/app-plan/scripts/search-apps.py" 'def main():' 'def main():
    raise SystemExit(clean("x"))'
expect_audit "sys.exit に文を渡すと" "SystemExit に式を渡す .py" python-scripts

reset_base
replace "$base/dotclaude/hooks/ctx-limit-read.py" 'run_hook("ctx-limit-read", main)' 'main()'
expect_audit "dotclaude/hooks/ctx-limit-read.py:1: main を run_check か run_gate か run_hook で包む" "run_hook で包まないフック" entry-wrappers

reset_base
replace "$base/bin/docs-tech-icons.py" 'run_main(main)' 'main()'
expect_audit "bin/docs-tech-icons.py:1: main を run_main で包む" "run_main で包まない .py" entry-wrappers

reset_base
replace "$base/lib/bin/docs_section/sections.py" 'run_main(main)' 'main()'
expect_audit "lib/bin/docs_section/sections.py:1: main を run_main で包む" "run_main で包まない lib の .py" entry-wrappers

reset_base
printf "." >"$base/bin/docs-section.jq"
expect_audit "bin/docs-section.jq:1: bin/ には入口だけを置く。同じ名前の中身は lib/ に移す: docs-section" "bin に置いた中身" script-entries

reset_base
printf "python3 -I -c 'print(1)'\n" >>"$base/tests/hooks/ctx-limit-read.sh"
expect_audit "tests/hooks/ctx-limit-read.sh" "テストの中のインラインの Python" test-inline-python

reset_base
printf 'out=$(%s -I -c %s)\n' "python3" "'print(1)'" >>"$base/tests/hooks/ctx-limit-read.sh"
expect_audit "tests/hooks/ctx-limit-read.sh" "コマンド置換の中のインラインの Python" test-inline-python

reset_base
printf 'printf "%s %%s\\n" x >&2\n' NG >>"$base/dotclaude/skills/ui-record/scripts/record-video.sh"
expect_audit "失敗を stderr に出している" "printf で NG を stderr に出す .sh" shell-scripts

reset_base
printf 'echo "だめ" >&2\nexit 1\n' >>"$base/dotclaude/skills/ui-record/scripts/record-video.sh"
expect_audit "失敗を stderr に出している" "NG を付けずに stderr に出して止まる .sh" shell-scripts

reset_base
replace "$base/dotclaude/skills/pr-prune/SKILL.md" '## 報告' '## 結果'
expect_audit "## 報告 が無い" "SKILL.md に報告の節が無い" skill-fields

reset_base
printf '\n## 入力\n\nx\n' >>"$base/dotclaude/skills/ctx-report/SKILL.md"
expect_audit "## 入力 は" "SKILL.md の節の順が違う" skill-fields

reset_base
printf '\n~~~text\n```swift\n~~~\n\n## 入力\n\nx\n' >>"$base/dotclaude/skills/ctx-report/SKILL.md"
expect_audit "## 入力 は" "チルダの囲みの中のバッククォートで、囲みの外の見出しを見落とさない" skill-fields

reset_base
printf '\n## 補足\n\nx\n' >>"$base/dotclaude/agents/explorer.md"
expect_audit "最後の ## は「返す形」" "agents の最後の節が返す形ではない" agents

reset_base
mv "$base/dotclaude/hooks/swift-format.py" "$base/dotclaude/hooks/format-swift.py"
expect_audit "名前の接頭語が接頭語の表に無い: format-swift.py" "表に無い接頭語のフック" prefixes

reset_base
mv "$base/bin/docs-section.sh" "$base/bin/store-section.sh"
expect_audit "接頭語 store- は bin に使わない" "使う所の違う接頭語" prefixes

reset_base
replace "$base/docs/config/development.md" '| `record` |' '| `glue`・`record` |'
mv "$base/dotclaude/skills/ui-record/scripts/tile-frames.sh" "$base/dotclaude/skills/ui-record/scripts/glue-frames.sh"
replace "$base/dotclaude/skills/ui-record/SKILL.md" 'tile-frames.sh' 'glue-frames.sh'
expect_audit OK "動詞の表にある動詞で始まるスクリプト"

reset_base
mv "$base/dotclaude/skills/ui-record/scripts/record-video.sh" "$base/dotclaude/skills/ui-record/scripts/video-record.sh"
expect_audit "頭の動詞が動詞の表に無い: video" "動詞で始まらないスクリプト" script-verbs

reset_base
printf '\n`hooks/<名前>.py` と `scripts/verify.sh` を読む。\n' >>"$base/docs/app/ios-architecture.md"
expect_audit OK "印の入ったパスと、アプリのひな形にあるパス"

reset_base
printf '\n`hooks/nothing.py` を読む。\n' >>"$base/docs/app/ios-architecture.md"
expect_audit "参照先が無い: hooks/nothing.py" "無いファイルへのパス" paths

reset_base
printf '\n`tests/nothing.sh` を読む。\n' >>"$base/docs/app/ios-architecture.md"
expect_audit "参照先が無い: tests/nothing.sh" "tests/ に無いファイルへのパス" paths

reset_base
add_ledger_row "$base/docs/config/improvements.md" '| 🟡 低 | 前置きだけの文 | 中身 |'
expect_audit "台帳の場所の先頭にパスが無い: 前置きだけの文" "台帳の場所にパスが無い行" ledger

reset_base
add_ledger_row "$base/docs/config/improvements.md" '| 🟡 低 | 前置きの文 `dotclaude/skills/pr-create/scripts/hash-state.sh` | 中身 |'
expect_audit "台帳の場所の先頭にパスが無い: 前置きの文" "台帳の場所のパスが先頭に無い行" ledger

reset_base
add_ledger_row "$base/docs/config/improvements.md" '| 🟡 低 | `README.nothing` | 中身 |'
expect_audit "台帳の場所のパスが無い: README.nothing" "台帳の場所の、根に置く文書のパスが無い行" ledger

reset_base
add_ledger_row "$base/docs/config/improvements.md" '| 🟡 低 | `hooks/nothing.sh` | 中身 |'
expect_audit "台帳の場所のパスが無い: hooks/nothing.sh" "台帳の場所のパスが無い行" ledger

reset_base
rm "$base/docs/config/improvements.md"
expect_audit "台帳が無い" "台帳のファイルが無い時に NG を出す" ledger

reset_base
replace "$base/dotclaude/skills/app-init/templates/ios-app/Makefile" 'scripts/render-snapshots.sh' 'scripts/render.sh'
expect_audit "claude-config の参照先が無い: dotclaude/skills/ui-snapshot/scripts/render.sh" "ひな形の Makefile が無いスクリプトを呼ぶ" template-scripts

reset_base
printf '\n__Nothing__\n' >>"$base/dotclaude/skills/app-init/templates/ios-app/docs/roadmap.md"
expect_audit "tokens に無い印: __Nothing__" "ひな形に置き換えない印がある" template-tokens

reset_base
printf '\n# __Bundle__\n' >>"$base/dotclaude/skills/app-init/templates/ios-app/Makefile"
expect_audit "tokens に無い印: __Bundle__" "ios-app の深い階層の印も見る" template-tokens

reset_base
replace "$base/dotclaude/skills/app-init/scripts/replace-placeholders.py" '("__Summary__",' '("<Summary>",'
expect_audit "tokens に __<名前>__ でない文字列がある: <Summary>" "tokens に印の形でない文字列がある" template-tokens

reset_base
printf '\n\ndef extra(text):\n    return text.replace("<x>", "y")\n' >>"$base/dotclaude/skills/app-init/scripts/replace-placeholders.py"
expect_audit "tokens を通さずに文字列を置き換えている: <x>" "tokens を通さずに置き換える" template-tokens

reset_base
printf '\n`${CLAUDE_SKILL_DIR}/templates/<セット>/` を写す。\n' >>"$base/dotclaude/skills/ui-snapshot/SKILL.md"
expect_audit OK "印の入った CLAUDE_SKILL_DIR の参照"

reset_base
printf '\n`${CLAUDE_SKILL_DIR}/templates/nothing/` を写す。\n' >>"$base/dotclaude/skills/ui-snapshot/SKILL.md"
expect_audit "参照先が無い: templates/nothing" "無いひな形への CLAUDE_SKILL_DIR の参照" skill-references

reset_base
replace "$base/dotclaude/agents/implementer.md" 'model: sonnet
' 'model: sonnet
tools: Read, Edit
'
expect_audit OK "書き換えるエージェントは Edit を持てる"

reset_base
replace "$base/dotclaude/agents/explorer.md" 'tools: Read, Grep, Glob, Bash
' ''
expect_audit "書き換えないエージェントは tools を書き" "書き換えないエージェントが全部の道具を持つ" agents

reset_base
replace "$base/dotclaude/agents/explorer.md" 'tools: Read, Grep, Glob, Bash' 'tools: Read, Grep, Glob, Bash, Write'
expect_audit "書き換えないエージェントは tools を書き" "書き換えないエージェントが Write を持つ" agents

reset_base
replace "$base/dotclaude/agents/reviewer.md" 'tools: Read, Grep, Glob, Bash' 'tools: Read, Grep, Glob, Bash, NotebookEdit'
expect_audit "書き換えないエージェントは tools を書き" "書き換えないエージェントが NotebookEdit を持つ" agents

reset_base
replace "$base/dotclaude/agents/reviewer.md" 'tools: Read, Grep, Glob, Bash' 'tools:
  - Read
  - Write'
expect_audit "書き換えないエージェントは tools を書き" "tools を配列で書いて Write を持つ書き換えないエージェント" agents

reset_base
replace "$base/dotclaude/skills/app-init/templates/ios-app/CLAUDE.md" '## 構成
' '## コードの書き方
'
expect_audit OK "ひな形の CLAUDE.md の節が決まった順"

reset_base
replace "$base/dotclaude/skills/app-init/templates/ios-app/CLAUDE.md" '## 作業の進め方' '## 進め方'
expect_audit "CLAUDE.md の ## は" "ひな形の CLAUDE.md の節の順が違う" claude-templates

reset_base
printf '\n[r](docs/roadmap.md)\n' >>"$base/dotclaude/skills/app-init/templates/ios-app/README.md"
expect_audit OK "ひな形の中で、写した後に辿れるリンク"

reset_base
printf '\n[x](docs/nothing.md)\n' >>"$base/dotclaude/skills/app-init/templates/ios-app/README.md"
expect_audit "リンク先が無い: docs/nothing.md" "ひな形の中の壊れたリンク" links

reset_base
printf 'value = 1\n' >"$base/lib/hookIO.py"
expect_audit "lib/hookIO.py:1: lib の名前は" "snake_case でない lib" names

reset_base
printf 'value = 1\n' >"$base/lib/hook_extra.py"
expect_audit "lib/hook_extra.py:1: lib/README.md の表に載っていない" "lib/README.md に無い lib" names

reset_base
printf 'helper() { :; }\n' >"$base/tests/support/test-helpers.sh"
expect_audit "tests/support/test-helpers.sh:1: tests/support の名前は" "snake_case でない tests/support" names

reset_base
cp "$base/dotclaude/agents/explorer.md" "$base/dotclaude/agents/search.md"
expect_audit "dotclaude/agents/search.md:1: エージェントの名前は" "-er で終わらないエージェント" names

reset_base
printf 'x\n' >"$base/dotclaude/hooks/notes.txt"
expect_audit "dotclaude/hooks/notes.txt:1: hooks/ に置く .py 以外のファイルは run.sh だけ" "hooks/ の run.sh 以外の .py でないファイル" names

reset_base
expect_audit "検査の名前が無い: nothing" "無い検査の名前" nothing

reset_base
printf 'def check_extra():\n    yield __file__, 1, "足した検査が走った"\n' >"$base/lib/bin/config_audit/extra.py"
expect_audit "lib/bin/config_audit/extra.py:1: 足した検査が走った" "置いただけの検査が走る" extra
expect_audit "lib/bin/config_audit/extra.py:1: 足した検査が走った" "置いただけの検査が、全部の検査に入る" extra

reset_base
mkdir -p "$base/tools"
printf '#!/bin/bash\n' >"$base/tools/extra.sh"
expect_audit "tools/extra.sh:1: 置ける場所の表に無い場所にある" "表に無い最上位のフォルダ" places

reset_base
printf 'x\n' >"$base/dotclaude/notes.txt"
expect_audit "dotclaude/notes.txt:1: 置ける場所の表に無い場所にある" "dotclaude/ の直下の見知らぬファイル" places

reset_base
mkdir -p "$base/bin/extra"
printf '#!/bin/bash\n' >"$base/bin/extra/docs-extra.sh"
expect_audit "bin/extra/docs-extra.sh:1: 置ける場所の表に無い場所にある" "平らに並べる所の子フォルダ" places

reset_base
mkdir -p "$base/tools"
printf '#!/bin/bash\n' >"$base/tools/extra.sh"
replace "$base/docs/config/layout.md" '| `tests/support/*.sh` | テストの共通の処理 |' '| `tests/support/*.sh` | テストの共通の処理 |
| `tools/*.sh` | 道具 |'
expect_audit OK "表に行を足した場所" places

reset_base
git -C "$base" rm -q docs/images/tech.svg
expect_audit '置ける場所の表の場所に、当たるファイルが無い: docs/images/*.svg' "当たるファイルの無い行" places

reset_base
replace "$base/docs/config/layout.md" '### 置ける場所の表' '### 置き場所'
expect_audit "置ける場所の表が読めない" "置ける場所の表が無い" places

add_tests() {
    local index
    for ((index = 1; index <= $1 - tests_now; index++)); do
        printf '#!/bin/bash\n' >"$base/tests/skills/zz_extra_$index.sh"
    done
}

tests_now=$(git -C "$base" ls-files 'tests/skills/*.sh' | grep -c .)

reset_base
add_tests 30
expect_audit OK "テストが上限ちょうどの 30 本" limits

reset_base
add_tests 31
expect_audit 'tests/skills/*.sh のファイルが 31 本で、上限の 30 本を超えた' "テストが上限を超えた" limits

skills_now=$(git -C "$base" ls-files 'dotclaude/skills/pr-*/SKILL.md' | grep -c .)

add_skills() {
    local index name
    for ((index = 1; index <= $1 - skills_now; index++)); do
        name=pr-zz_extra_$index
        mkdir -p "$base/dotclaude/skills/$name"
        cp "$base/dotclaude/skills/pr-prune/SKILL.md" "$base/dotclaude/skills/$name/SKILL.md"
    done
}

reset_base
add_skills 6
expect_audit OK "同じ接頭語のスキルが上限ちょうどの 6 個" limits

reset_base
add_skills 7
expect_audit '頭が pr のファイルが 7 本で、上限の 6 本を超えた' "同じ接頭語のスキルが上限を超えた" limits

folders_now=$(git -C "$base" ls-files 'lib/hooks/*/*' | cut -d/ -f1-3 | sort -u | grep -c .)

add_lib_folders() {
    local index
    for ((index = 1; index <= $1 - folders_now; index++)); do
        mkdir -p "$base/lib/hooks/zz_extra_$index"
        printf 'value = 1\n' >"$base/lib/hooks/zz_extra_$index/extra.py"
    done
}

reset_base
add_lib_folders 8
expect_audit OK "lib の子フォルダが上限ちょうどの 8 個" limits

reset_base
add_lib_folders 9
expect_audit 'lib/hooks/*/* の子フォルダが 9 個で、上限の 8 個を超えた' "lib の子フォルダが上限を超えた" limits

reset_base
replace "$base/docs/config/layout.md" '| `tests/skills/*.sh` | 全部 | 30 |' '| `tests/skills/*.sh` | 全部 | 多い |'
expect_audit '分ける合図の表の行は、数えるものを 全部・同じ頭・子フォルダ のどれか、上限を数字にする: tests/skills/*.sh' "上限が数字でない行" limits

reset_base
replace "$base/docs/config/layout.md" '| `bin/*` | 全部 | 10 |' '| `bins/*` | 全部 | 10 |'
expect_audit '分ける合図の表の場所に、当たるファイルが無い: bins/*' "当たるファイルの無い上限の行" limits

reset_base
printf 'def main():\n    pass\n\n\nif __name__ == "__main__":\n    main()\n' >"$base/lib/bin/config_audit/extra.py"
expect_audit "lib/bin/config_audit/extra.py:1: main を run_main で包む" "run_main で包まない、lib の子フォルダの .py" entry-wrappers

reset_base
mkdir -p "$base/dotclaude/commands"
printf 'x\n' >"$base/dotclaude/commands/extra.md"
expect_audit "dotclaude/commands を入れる処理が config-install.sh に無い" "入れる処理の無い種類" install-targets

reset_base
printf 'value = 1\n' >"$base/lib/pr_gate.py"
expect_audit "lib/pr_gate.py:1: 持ち主が 1 つの中身は、lib の直下に置かない。lib/hooks/pr_gate/ に置く" "持ち主が 1 つの中身を lib の直下に置く" lib-owners

reset_base
printf 'value = 1\n' >"$base/lib/config_install_extra.py"
expect_audit "lib/config_install_extra.py:1: 持ち主が 1 つの中身は、lib の直下に置かない。lib/bin/config_install/ に置く" "持ち主の名前で始まる中身を lib の直下に置く" lib-owners

reset_base
mkdir -p "$base/lib/hooks/misc"
printf 'value = 1\n' >"$base/lib/hooks/misc/one.py"
printf 'value = 1\n' >"$base/lib/hooks/misc/two.py"
expect_audit "lib の子フォルダは、<種類>/<持ち主> にする。種類は bin・hooks・skills、持ち主はその名前を snake_case にする: hooks/misc" "持ち主でない名前の子フォルダ" lib-owners

reset_base
mkdir -p "$base/lib/bin/pr_gate"
printf 'value = 1\n' >"$base/lib/bin/pr_gate/one.py"
expect_audit "lib の子フォルダは、<種類>/<持ち主> にする。種類は bin・hooks・skills、持ち主はその名前を snake_case にする: bin/pr_gate" "持ち主の種類と合わない子フォルダ" lib-owners

reset_base
mkdir -p "$base/lib/pr_gate"
printf 'value = 1\n' >"$base/lib/pr_gate/one.py"
expect_audit "lib の子フォルダは、<種類>/<持ち主> にする。種類は bin・hooks・skills、持ち主はその名前を snake_case にする: pr_gate" "種類のフォルダに入れない子フォルダ" lib-owners

reset_base
mkdir -p "$base/lib/hooks/pr_gate"
printf 'value = 1\n' >"$base/lib/hooks/pr_gate/one.py"
expect_audit OK "1 本だけの子フォルダ" lib-owners

reset_base
printf 'value = 1\n' >"$base/lib/bin/config_audit/extra.py"
expect_audit "lib/bin/config_audit/extra.py:1: lib/README.md の表に載っていない" "lib/README.md に無い、子フォルダの中身" names

reset_base
cp "$base/docs/config/testing.md" "$base/docs/config/Test_Notes.md"
expect_audit "docs/config/Test_Notes.md:1: docs/ の文書の名前は" "kebab-case でない docs の文書" names

reset_base
printf 'echo "${CC_UI_EXTRA:-}"\n' >>"$base/dotclaude/skills/ui-record/scripts/tile-frames.sh"
expect_audit "環境変数が components.md の環境変数の表に無い: CC_UI_EXTRA" "表に無い環境変数" env-names

reset_base
replace "$base/docs/usage/components.md" '| `CC_UI_DEVICE` |' '| `CC_UI_GHOST` | ui-snapshot | 無い変数 |
| `CC_UI_DEVICE` |'
expect_audit "環境変数の表にあるが、どのフックもスクリプトも読んでいない: CC_UI_GHOST" "どこも読まない環境変数の行" env-names

reset_base
cp "$base/dotclaude/hooks/shell-check.py" "$base/dotclaude/hooks/shell-extra.py"
expect_audit "dotclaude/hooks/shell-extra.py:1: settings.json に登録が無いフック: shell-extra" "登録の無いフック" hook-registered

rewrite_settings() {
    local file=$1/dotclaude/settings.json tmp
    tmp=$(mktemp "$work/tmp.XXXXXX")
    jq "$2" "$file" >|"$tmp" && mv "$tmp" "$file"
}

reset_base
rewrite_settings "$base" '.permissions.allow |= reverse'
expect_audit "許可は道具の名前の順、同じ道具はコマンドと引数の順に並べる" "名前の順でない許可" settings-order

reset_base
rewrite_settings "$base" '.permissions.allow += ["Read(//a/**)", "WebSearch"]'
expect_audit OK "道具ごとにまとめた許可" settings-order

reset_base
rewrite_settings "$base" '.hooks |= {PostToolUse, PreToolUse}'
expect_audit "フックのイベントは PreToolUse → PostToolUse → Stop の順に並べる" "Post が先のイベント" settings-order

reset_base
rewrite_settings "$base" '.hooks.PreToolUse |= reverse'
expect_audit "PreToolUse の matcher は名前の順に並べる" "名前の順でない matcher" settings-order

reset_base
rewrite_settings "$base" '(.hooks.PreToolUse[] | select(.matcher == "Bash") | .hooks) |= reverse'
expect_audit "PreToolUse の Bash のフックは名前の順に並べる" "名前の順でないフック" settings-order

reset_base
replace "$base/bin/docs-tech-icons.py" 'os.path.realpath(__file__)' 'os.path.abspath(__file__)'
expect_audit "bin/docs-tech-icons.py:9: lib を読む行は、この形にそろえる" "lib を読む行の別の書き方" python-scripts

reset_base
replace "$base/dotclaude/hooks/shell-check.py" '"..", "..", "lib"' '"..", "lib"'
expect_audit "dotclaude/hooks/shell-check.py:7: lib を読む行は、この形にそろえる" "lib を読む行の深さの違い" python-scripts

reset_base
mkdir -p "$base/tools"
printf '#!/bin/bash\n' >"$base/tools/extra.sh"
printf '\n`tools/nothing.sh` を読む。\n' >>"$base/docs/app/ios-architecture.md"
expect_audit "参照先が無い: tools/nothing.sh" "足した最上位のフォルダへのパスも見る" paths

reset_base
replace "$base/docs/usage/components.md" '| `CC_UI_DEVICE` |' '| `CC_APPS_DIR_X` | ui-snapshot | 順の乱れ |
| `CC_UI_DEVICE` |'
expect_audit "表の行が名前の順でない: CC_APPS_DIR_X" "表の行が名前の順でない" table-order

reset_base
expect_audit OK "表の行が名前の順なら通る" table-order

pad_rule() {
    local file=$base/dotclaude/rules/code-comments.md size
    size=$(wc -c <"$file")
    head -c "$(($1 - size))" /dev/zero | tr '\0' x >>"$file"
}

reset_base
pad_rule 30000
expect_audit OK "上限ちょうどの rules は通る" rules-size

reset_base
pad_rule 30001
expect_audit "rules が 30000 バイトを超えていて丸ごと読めない（30001 バイト）" "上限を超えた rules" rules-size

finish
