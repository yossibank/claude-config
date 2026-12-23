---
name: pr-prune
description: マージされた PR の反映と片付けをする。手元の main に反映し、ワークツリーとブランチを消す。PR がマージされたと分かった時や、人が片付けを頼んだ時に使う。
argument-hint: "<リポジトリ> <ブランチ> <PR 番号> [...]"
allowed-tools: Bash(${CLAUDE_SKILL_DIR}/scripts/prune-merged.sh *)
---

# マージの後の片付け

マージされた PR を手元の main に反映し、ワークツリーとブランチを片付ける手順。

## 入力

| 入力 | 中身 |
| --- | --- |
| `$ARGUMENTS` | PR ごとの「リポジトリ・ブランチ・PR 番号」の組 |

## 手順

片付けは、次の順に進める。

1. 今のセッションが入っているワークツリーがあれば、下の「入っているワークツリーの消し方」で先に消す。prune-merged.sh では消せない。
2. 組ごとに、prune-merged.sh を実行する。

```sh
${CLAUDE_SKILL_DIR}/scripts/prune-merged.sh <リポジトリ> <ブランチ> <PR 番号>
```

## 入っているワークツリーの消し方

今のセッションが入っているワークツリーは、次の順に消す。

1. `git fetch` する。
2. 中身が既定のブランチと同じかを、`git diff --quiet origin/<既定のブランチ> HEAD` で確かめる。
3. `git status --porcelain` が空かを確かめる。
4. 両方を満たしたら、`ExitWorktree` で消す。

## prune-merged.sh がすること

prune-merged.sh は、次の順に確かめる。満たさないものがあれば、`NG` の行を出して止まり、ワークツリーとブランチを残す。

1. `gh pr view` で PR を読めて、`MERGED` である。
2. 手元が既定のブランチで、未 commit の変更が無い。
3. `pull --ff-only` の後、手元が `origin` と同じである。
4. ブランチの中身が、既定のブランチに入っている。

GitHub 上のブランチは消さない。残っているかを `ls-remote` で見て、`OK` の行に出す。

ブランチの中身が入っているかは、次のどれかで見る。PR の head が手元に無ければ、`pull/<番号>/head` から取ってくる。

- PR の head と同じか、その祖先である
- 中身が PR の head と同じである（GitHub で付け替えられた head）
- `origin` の既定のブランチの祖先である
- 差分が、既定のブランチに入っている

最後に `disk-sweep.sh` を呼ぶ。消すものは、下の文書の「スクリプト」と「環境変数」にある。

```text
~/Applications/AI/claude-config/docs/usage/components.md
```

## 積んだブランチの付け替え

squash でマージすると、上に積んだブランチは元の commit を持ったまま残り、main とぶつかる。prune-merged.sh は、片付けの後に `replace-base.sh` を呼んで、積んだブランチを付け替える。対象は、マージしたブランチの元の先頭を含む手元のブランチである。

| 場面 | すること |
| --- | --- |
| 見つける | 元の先頭を祖先に持つブランチを、積んだ数の少ない順に並べる。元の先頭は、手元のブランチと PR の head の新しい方である |
| 見送る | 元の先頭が PR の base に入っている時は、squash ではないので何もしない |
| 載せ直す | `rebase --onto` で、そのブランチの commit だけを PR の base に載せ直す。孫は、付け替えた子の上に載せ直す |
| 場所 | ブランチのワークツリーで rebase する。ワークツリーが無ければ一時のワークツリーを作る |
| push | origin にあるものは、`--force-with-lease` で push する。条件は、付け替える前に `ls-remote` で取った origin の先頭である |
| 止まる | 次の時は `NG` を出して元のまま残し、その上に積んだブランチも付け替えない。未 commit の変更・rebase や merge の途中・コンフリクト・origin が手元より先に進んでいる時 |

PR の base は、GitHub が付け替える。要る設定は、下の文書の「積んだ PR のための設定」にある。

```text
~/Applications/AI/claude-config/docs/usage/setup.md
```

## 報告

prune-merged.sh が出す `OK` と `NG` の行を、リポジトリごとの表にして返す。`NG` があれば、その理由と、次にすることを書く。

付け替えの `NG` には、そのワークツリーでやり直す手順を添える。`rebase --onto origin/<既定のブランチ> <元の先頭>` を走らせ、コンフリクトを解く。

## 制約

マージそのものは、このスキルではしない。
