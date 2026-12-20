#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"

export HOME="$work/home"
export CC_UI_WORK_DIR="$work/snap"
export CC_DISK_MIN_FREE_GB=0
mkdir -p "$HOME"
prune="$root/dotclaude/skills/pr-prune/scripts/prune-merged.sh"
fake_gh '[[ -z ${GH_FAIL:-} ]] || exit 1
echo "${GH_PR:-MERGED x x}"'
fake_command xcrun "echo \"\$*\" >>\"$work/xcrun.log\""
repo="$work/repo"
clone_with_origin "$repo"

git -C "$repo" checkout -q -b feat/done
echo d >"$repo/d.md"
commit "$repo" done
git -C "$repo" push -q origin feat/done
done_head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" checkout -q main
git -C "$repo" merge -q --squash feat/done >/dev/null && commit "$repo" "squash"
git -C "$repo" push -q origin main
git -C "$repo" push -q origin --delete feat/done

git -C "$repo" checkout -q -b feat/open
echo e >"$repo/e.md"
commit "$repo" open
git -C "$repo" checkout -q main
git -C "$repo" worktree add -q "$work/open-tree" feat/open

expect "使い方" "prune: 引数が足りなければ NG" bash "$prune" "$repo" feat/done
GH_PR="OPEN $done_head feat/done" expect "MERGED ではない" "prune: マージ前は止まる" bash "$prune" "$repo" feat/done 1
GH_PR="MERGED $done_head feat/done" expect OK "prune: squash でマージしたブランチを消す" bash "$prune" "$repo" feat/done 1
if git -C "$repo" rev-parse -q --verify refs/heads/feat/done >/dev/null; then
    ng "prune: ブランチが消えた"
else
    ok "prune: ブランチが消えた"
fi
GH_PR="MERGED x feat/open" expect "入っていない" "prune: 中身が入っていないブランチは残す" bash "$prune" "$repo" feat/open 2
check "prune: 入っていないブランチのワークツリーは残す" test -d "$work/open-tree"
git -C "$repo" worktree add -q -b feat/kept "$work/kept-tree" main
echo note >"$work/kept-tree/note.md"
GH_PR="MERGED x feat/kept" expect "ワークツリーを消せない" "prune: 未追跡のファイルがあるワークツリーは消さずに止まる" bash "$prune" "$repo" feat/kept 4
check "prune: 未追跡のファイルは残る" test -f "$work/kept-tree/note.md"
git -C "$repo" checkout -q -b feat/rebased main
echo r >"$repo/r.md"
commit "$repo" rebased
rebased_head=$(git -C "$repo" -c user.name=t -c user.email=t@t commit-tree "HEAD^{tree}" -p main -m "rebased on github")
git -C "$repo" checkout -q main
git -C "$repo" merge -q --squash feat/rebased >/dev/null && commit "$repo" "squash rebased"
echo r2 >"$repo/r.md"
commit "$repo" "change r after merge"
git -C "$repo" push -q origin main
GH_PR="MERGED $rebased_head feat/rebased" expect OK "prune: 中身がマージした PR の先頭と同じなら、コミットが違っても消す" bash "$prune" "$repo" feat/rebased 5
git -C "$repo" checkout -q -b feat/binary main
printf '\x89PNG\x00\x01\x02' >"$repo/icon.png"
commit "$repo" binary
git -C "$repo" checkout -q main
git -C "$repo" merge -q --squash feat/binary >/dev/null && commit "$repo" "squash binary"
echo a2 >"$repo/a.md"
commit "$repo" "change a after merge"
git -C "$repo" push -q origin main
GH_PR="MERGED x feat/binary" expect OK "prune: 画像を含む squash のブランチも、main が進んだ後に消せる" bash "$prune" "$repo" feat/binary 7
git -C "$repo" checkout -q --orphan feat/orphan
git -C "$repo" rm -rfq .
echo o >"$repo/o.md"
commit "$repo" orphan
git -C "$repo" checkout -q main
GH_PR="MERGED x feat/orphan" expect "入っていない" "prune: main と共通の祖先が無いブランチは残す" bash "$prune" "$repo" feat/orphan 12
check "prune: 共通の祖先が無いブランチを消さない" git -C "$repo" rev-parse -q --verify refs/heads/feat/orphan
echo dirty >"$repo/dirty.md"
GH_PR="MERGED x feat/x" expect "未 commit" "prune: 手元に変更があれば止まる" bash "$prune" "$repo" feat/x 3
rm -f "$repo/dirty.md"

export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
git -C "$repo" checkout -q -b feat/base main
echo b1 >"$repo/b.md"
commit "$repo" base
git -C "$repo" push -q origin feat/base
base_head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" checkout -q -b feat/child
echo b2 >"$repo/b.md"
commit "$repo" child
git -C "$repo" push -q origin feat/child
git -C "$repo" checkout -q -b feat/grand
echo g >"$repo/g.md"
commit "$repo" grand
git -C "$repo" checkout -q main
git -C "$repo" worktree add -q "$work/child-tree" feat/child
git -C "$repo" merge -q --squash feat/base >/dev/null && commit "$repo" "squash base"
git -C "$repo" push -q origin main
out=$(GH_PR="MERGED $base_head feat/base" bash "$prune" "$repo" feat/base 6 2>&1)
match "restack: squash でマージした下のブランチの上の子を、main に載せ直して push する" "$out" "*OK 付け替えた: feat/child（push した）*"
match "restack: 孫も、付け替えた子の上に載せ直す" "$out" "*OK 付け替えた: feat/grand（origin に無いので push していない）*"
check "restack: 子の親が main の先頭になる" test "$(git -C "$repo" rev-parse feat/child^)" == "$(git -C "$repo" rev-parse main)"
check "restack: 孫の親が付け替えた子になる" test "$(git -C "$repo" rev-parse feat/grand^)" == "$(git -C "$repo" rev-parse feat/child)"
check "restack: 子の中身は子の変更のまま" test "$(cat "$work/child-tree/b.md")" == b2
check "restack: origin の子も付け替えた先になる" test "$(git -C "$repo" rev-parse origin/feat/child)" == "$(git -C "$repo" rev-parse feat/child)"
check "restack: 一時のワークツリーを残さない" test -z "$(git -C "$repo" worktree list | grep 'feat/grand')"

git -C "$repo" checkout -q -b feat/ff main
echo f >"$repo/f.md"
commit "$repo" ff
ff_head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" checkout -q main
git -C "$repo" merge -q --ff-only feat/ff
git -C "$repo" push -q origin main
git -C "$repo" branch -q feat/after main
after_head=$(git -C "$repo" rev-parse feat/after)
git -C "$repo" branch -q feat/ff-child feat/ff
ff_child_head=$(git -C "$repo" rev-parse feat/ff-child)
out=$(GH_PR="MERGED $ff_head feat/ff" bash "$prune" "$repo" feat/ff 8 2>&1)
match "restack: squash でないマージでは付け替えない" "$out" "OK repo:*"
check "restack: main から切ったブランチはそのまま" test "$(git -C "$repo" rev-parse feat/after)" == "$after_head"
check "restack: squash でないマージでは、積んだ子のブランチもそのまま" test "$(git -C "$repo" rev-parse feat/ff-child)" == "$ff_child_head"
check "restack: squash でないマージの子は、元の親を祖先に持ち続ける" git -C "$repo" merge-base --is-ancestor "$ff_head" feat/ff-child

git -C "$repo" checkout -q -b feat/base2 main
echo x >"$repo/a.md"
commit "$repo" base2
base2_head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" checkout -q -b feat/kid
echo y >"$repo/a.md"
commit "$repo" kid
kid_head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" checkout -q -b feat/dirty-kid feat/base2
echo k >"$repo/k.md"
commit "$repo" dirty-kid
git -C "$repo" checkout -q -b feat/busy-kid feat/base2
echo m >"$repo/m.md"
commit "$repo" busy-kid
git -C "$repo" checkout -q main
git -C "$repo" worktree add -q "$work/dirty-tree" feat/dirty-kid
git -C "$repo" worktree add -q "$work/busy-tree" feat/busy-kid
mkdir -p "$(git -C "$work/busy-tree" rev-parse --path-format=absolute --git-path rebase-merge)"
echo note >"$work/dirty-tree/note.md"
git -C "$repo" merge -q --squash feat/base2 >/dev/null && commit "$repo" "squash base2"
echo z >"$repo/a.md"
commit "$repo" "change a after merge"
git -C "$repo" push -q origin main
GH_PR="MERGED $base2_head feat/base2" expect "NG 付け替えなかった: feat/kid（コンフリクトした）" "restack: コンフリクトしたら NG を出す" bash "$prune" "$repo" feat/base2 7
check "restack: コンフリクトしたブランチは元のまま残す" test "$(git -C "$repo" rev-parse feat/kid)" == "$kid_head"
GH_PR="MERGED $base2_head feat/base2" expect "未 commit の変更がある" "restack: ワークツリーに未 commit の変更があれば付け替えない" bash "$prune" "$repo" feat/base2 7
GH_PR="MERGED $base2_head feat/base2" expect "rebase か merge の途中である" "restack: rebase の途中のワークツリーは付け替えない" bash "$prune" "$repo" feat/base2 7
check "restack: 途中の rebase を中止しない" test -d "$(git -C "$work/busy-tree" rev-parse --path-format=absolute --git-path rebase-merge)"

git -C "$repo" checkout -q -b feat/integ main
echo i >"$repo/i.md"
commit "$repo" integ
git -C "$repo" push -q origin feat/integ
git -C "$repo" checkout -q -b feat/topic
echo t1 >"$repo/t.md"
commit "$repo" topic
topic_head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" checkout -q -b feat/topic-kid
echo t2 >"$repo/t.md"
commit "$repo" topic-kid
git -C "$repo" checkout -q feat/integ
git -C "$repo" merge -q --squash feat/topic >/dev/null && commit "$repo" "squash topic"
git -C "$repo" push -q origin feat/integ
git -C "$repo" checkout -q main
out=$(GH_PR="MERGED $topic_head feat/topic feat/integ" bash "$prune" "$repo" feat/topic 9 2>&1)
match "restack: 既定以外の base にマージした時は、その base に載せ直す" "$out" "*OK 付け替えた: feat/topic-kid*"
check "restack: 子の親が PR の base の先頭になる" test "$(git -C "$repo" rev-parse feat/topic-kid^)" == "$(git -C "$repo" rev-parse origin/feat/integ)"

git -C "$repo" checkout -q -b feat/base3 main
echo c1 >"$repo/c.md"
commit "$repo" base3
base3_head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" checkout -q -b feat/ahead-kid
echo h1 >"$repo/h.md"
commit "$repo" ahead-kid
echo h2 >>"$repo/h.md"
commit "$repo" "ahead-kid from another machine"
git -C "$repo" push -q origin feat/ahead-kid
ahead_remote=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" checkout -q main
git -C "$repo" branch -q -f feat/ahead-kid feat/ahead-kid~1
git -C "$repo" merge -q --squash feat/base3 >/dev/null && commit "$repo" "squash base3"
git -C "$repo" push -q origin main
GH_PR="MERGED $base3_head feat/base3" expect "origin が手元より先に進んでいる" "restack: origin が手元より先に進んでいれば付け替えない" bash "$prune" "$repo" feat/base3 10
check "restack: 先に進んだ origin の commit を消さない" test "$(git -C "$repo" ls-remote origin refs/heads/feat/ahead-kid | cut -f1)" == "$ahead_remote"

git -C "$repo" checkout -q -b feat/base4 main
echo s1 >"$repo/s.md"
commit "$repo" base4
echo s2 >>"$repo/s.md"
commit "$repo" "base4 pushed later"
base4_head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" checkout -q -b feat/late-kid
echo l >"$repo/l.md"
commit "$repo" late-kid
git -C "$repo" checkout -q main
git -C "$repo" branch -q -f feat/base4 "$base4_head~1"
git -C "$repo" merge -q --squash "$base4_head" >/dev/null && commit "$repo" "squash base4"
git -C "$repo" push -q origin main
out=$(GH_PR="MERGED $base4_head feat/base4" bash "$prune" "$repo" feat/base4 11 2>&1)
match "restack: 手元が PR の head より遅れていても、PR の head の上の子を付け替える" "$out" "*OK 付け替えた: feat/late-kid*"
check "restack: 遅れていた時も子の親が main の先頭になる" test "$(git -C "$repo" rev-parse feat/late-kid^)" == "$(git -C "$repo" rev-parse main)"

git -C "$repo" checkout -q -b feat/base5 main
echo u1 >"$repo/u.md"
commit "$repo" base5
base5_head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" checkout -q -b feat/offline-kid
echo u2 >"$repo/u2.md"
commit "$repo" offline-kid
offline_head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" push -q origin feat/offline-kid
git -C "$repo" checkout -q main
git -C "$repo" merge -q --squash feat/base5 >/dev/null && commit "$repo" "squash base5"
git -C "$repo" push -q origin main
real_git=$(command -v git)
mkdir "$work/lsfail"
printf '#!/bin/bash\nfor arg in "$@"; do [[ $arg != ls-remote ]] || { echo "fatal: ls-remote が落ちた" >&2; exit 128; }; done\nexec %s "$@"\n' "$real_git" >"$work/lsfail/git"
chmod +x "$work/lsfail/git"
out=$(PATH="$work/lsfail:$PATH" GH_PR="MERGED $base5_head feat/base5" bash "$prune" "$repo" feat/base5 13 2>&1)
check "restack: ls-remote が落ちたら付け替えを見送って NG を出す" grep -qF "NG 付け替えなかった: feat/offline-kid（origin のブランチを確かめられない）" <<<"$out"
check "restack: 見送った子のブランチは元のまま" test "$(git -C "$repo" rev-parse feat/offline-kid)" == "$offline_head"

mkdir -p "$repo/pkg/.build"
git -C "$repo" checkout -q main
out=$(GH_PR="MERGED x feat/none" bash "$prune" "$repo" feat/none 14 2>&1)
match "clean: disk-sweep.sh の掃除の行を出す" "$out" "*OK 掃除: .build: 1 | 空き: *"
check "clean: リポジトリの .build を消す" test ! -d "$repo/pkg/.build"
match "prune: 手元のブランチが無く、GitHub にも無ければ「なし」と出す" "$out" "*GitHub 上のブランチ: なし*"

stack() {
    local name=$1
    git -C "$repo" checkout -q -b "feat/$name" main
    echo "$name" >"$repo/$name.md"
    commit "$repo" "$name"
    stack_head=$(git -C "$repo" rev-parse HEAD)
    git -C "$repo" checkout -q -b "feat/$name-kid"
    echo "$name-kid" >"$repo/$name-kid.md"
    commit "$repo" "$name-kid"
    git -C "$repo" push -q origin "feat/$name-kid"
    git -C "$repo" checkout -q main
    git -C "$repo" merge -q --squash "feat/$name" >/dev/null && commit "$repo" "squash $name"
    git -C "$repo" push -q origin main
}

git -C "$repo" checkout -q -b feat/side main
GH_PR="MERGED x feat/none" expect "手元が main ではない" "prune: 手元が main でなければ止まる" bash "$prune" "$repo" feat/none 20
git -C "$repo" checkout -q main
git -C "$repo" branch -q -D feat/side

GH_FAIL=1 expect "PR #21 を gh pr view で読めない" "prune: gh pr view で読めなければ止まる" bash "$prune" "$repo" feat/none 21

other="$work/other"
git clone -q "$work/repo.git" "$other" 2>/dev/null
echo remote >"$other/remote.md"
commit "$other" remote
git -C "$other" push -q origin main
echo local >"$repo/local.md"
commit "$repo" local
GH_PR="MERGED x feat/none" expect "pull --ff-only が通らない" "prune: 手元と origin が分かれていれば止まる" bash "$prune" "$repo" feat/none 22
git -C "$repo" fetch -q origin
git -C "$repo" reset -q --hard origin/main

echo ahead >"$repo/ahead.md"
commit "$repo" ahead
GH_PR="MERGED x feat/none" expect "origin に無い commit がある" "prune: 手元の main に origin に無い commit があれば止まる" bash "$prune" "$repo" feat/none 23
git -C "$repo" reset -q --hard origin/main

git -C "$repo" push -q origin main:refs/heads/feat/remote
out=$(GH_PR="MERGED x feat/remote" bash "$prune" "$repo" feat/remote 24 2>&1)
match "prune: GitHub 上のブランチが残っていれば「残っている」と出す" "$out" "*GitHub 上のブランチ: 残っている*"

out=$(PATH="$work/lsfail:$PATH" GH_PR="MERGED x feat/remote" bash "$prune" "$repo" feat/remote 25 2>&1)
match "prune: GitHub 上のブランチを確かめられなければ「確かめられなかった」と出す" "$out" "*GitHub 上のブランチ: 確かめられなかった*"

fake_command df 'exit 1'
out=$(GH_PR="MERGED x feat/none" bash "$prune" "$repo" feat/none 26 2>&1)
sweep_status=$?
rm -f "$work/bin/df"
check "prune: disk-sweep.sh が途中で止まれば、終了コード 1 で終わる" test "$sweep_status" -eq 1
match "prune: disk-sweep.sh が途中で止まれば、NG の行を出して続ける" "$out" "*NG 掃除: disk-sweep.sh が途中で止まった*"

stack wtfail
mkdir "$work/wtfail"
printf '#!/bin/bash\n[[ "$*" != *"worktree add"* ]] || { echo "fatal: worktree add が落ちた" >&2; exit 128; }\nexec %s "$@"\n' "$real_git" >"$work/wtfail/git"
chmod +x "$work/wtfail/git"
out=$(PATH="$work/wtfail:$PATH" GH_PR="MERGED $stack_head feat/wtfail" bash "$prune" "$repo" feat/wtfail 27 2>&1)
match "restack: 一時のワークツリーを作れなければ、理由を付けて付け替えない" "$out" "*NG 付け替えなかった: feat/wtfail-kid（一時のワークツリーを作れない）*"

stack pushfail
printf '#!/bin/bash\nexit 1\n' >"$work/repo.git/hooks/pre-receive"
chmod +x "$work/repo.git/hooks/pre-receive"
out=$(GH_PR="MERGED $stack_head feat/pushfail" bash "$prune" "$repo" feat/pushfail 28 2>&1)
rm -f "$work/repo.git/hooks/pre-receive"
match "restack: 付け替えた後に push できなければ、元の先頭を付けた NG を出す" "$out" "*NG 付け替えたが push できない: feat/pushfail-kid（*）。origin が先に進んでいないかを確かめる。付け替える前の先頭: *"

expect "NG 使い方" "replace-base: 引数が足りなければ NG" bash "$root/dotclaude/skills/pr-prune/scripts/replace-base.sh" "$repo" tip main

finish
