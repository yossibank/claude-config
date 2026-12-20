---
name: ui-snapshot
description: SwiftUI の画面・部品・ウィジェットを、シミュレーターでテストとして描いて PNG にする。見た目・余白・色・字体を変えた時や、場合ごとの見た目を比べたい時に使う。動きの確認は ui-record を使う。
argument-hint: "<パッケージのフォルダ> <セットのフォルダ> <出力先のフォルダ>"
allowed-tools: Bash(${CLAUDE_SKILL_DIR}/scripts/render-snapshots.sh *)
---

# 見た目を描いて確かめる

SwiftUI のビューを `ImageRenderer` で PNG に描き、見た目を確かめる手順。アプリを起動して画面を開かなくても、場合ごとの見た目を並べて比べられる。

## 手順

描く時は、次の順に進める。

1. 描く場合のセットを用意する。無ければ、下の「セット」に従って作る。
2. `render-snapshots.sh` を実行する。シミュレーターは、`CC_UI_DEVICE` に UDID を渡して選べる。渡さない時は、使える iPhone の最初の 1 台を使う。
3. 描いた PNG を、下の「出力の読み方」に従って読む。

```sh
${CLAUDE_SKILL_DIR}/scripts/render-snapshots.sh <パッケージのフォルダ> <セットのフォルダ> <出力先のフォルダ>
```

## render-snapshots.sh がすること

`render-snapshots.sh` は、次の順に進む。

1. パッケージのあるリポジトリを、写しのフォルダに写す。`.git` と、`.gitignore` で外すものは写さない。写しは `CC_UI_WORK_DIR`（既定は `~/Library/Caches/ui-snapshot`）の下に置く。
2. 写しの Package.swift に、テストのターゲット `UISnapshotTests` を足す。
3. セットに `patch.py` があれば、写しのパッケージのフォルダを渡して走らせる。
4. セットの `SnapshotTests.swift` と、名前を書く `SnapshotIndex.swift` を入れる。PNG は出力先の `.rendering` に描く。
5. シミュレーターで、そのテストだけを動かす。ビルドの成果物は、写しの `DerivedData` に置く。PNG にする処理が `No IDATs written` で落ちた時だけ、1 回描き直す。
6. テストが通れば、出力先の古い PNG と `index.jsonl` を描いたものに入れ替え、PNG の一覧を出す。通らなければ、前の PNG は残し、`NG` の行にログの場所を出して止まる。xcodebuild の全ログは、写しの `.build/ui-snapshot.log` に残す。
7. `CC_UI_CHECK_ZONE` にタイムゾーンの名前があれば、そのタイムゾーンでもう一度描いて比べる。変わった PNG があれば、名前を `NG` の行に出して止まる。

元のパッケージのファイルは書き換えない。写しのビルドの成果物は次の回に使い回す。
写しの横の `.origin` に元のフォルダを書く。`disk-sweep.sh` が、それで消す写しを選ぶ（`pr-prune` と週 1 回の launchd から呼ばれる）。

## セット

セットは、描く場合をまとめたフォルダである。アプリのリポジトリの `.claude/snapshots/<名前>/` に置く。中のファイルは、次のとおりである。

| ファイル | 要る時 | 中身 |
| --- | --- | --- |
| `SnapshotTests.swift` | いつも | 描く場合と大きさ。出力先は `__OUT__` と書き、`render-snapshots.sh` が置き換える |
| `targets.txt` | いつも | テストが依存するターゲットを、1 行に 1 つ書く。ほかのパッケージの製品は `<製品>:<パッケージ>` |
| `patch.py` | 外から渡せない値を差し替える時 | `sys.argv[1]` に渡る、写しの中のパッケージのフォルダを書き換える。`@Environment(\.widgetFamily)` を引数に変えるなど |

## 画面の名前

PNG を書くたびに、`SnapshotIndex.record` で人が読む名前を書く。名前は出力先の `index.jsonl` に、1 枚 1 行で入る。画像を並べて見る時は、ファイル名の代わりにこの名前で分ける。

| 引数 | 中身 | 例 |
| --- | --- | --- |
| `file` | PNG のファイル名 | `settings-wallet-edit-narrow.png` |
| `title` | 画面と場合を ` › ` で区切った名前。描き方の違いは入れない | `設定 › 口座の編集 › 長い名前` |
| `variant` | 幅・外観・文字の大きさなど、描き方の違い | `幅 320・ダーク・文字大` |

## ひな形

新しいセットは `${CLAUDE_SKILL_DIR}/templates/snapshot-tests/` から写す。画面の大きさと、ライト・ダークの 2 つを描き、画面の名前も書く形になっている。

`templates/snapshot-index/` は写さない。`render-snapshots.sh` がどのセットにも入れる部品である。

## 描いた見た目の限り

`ImageRenderer` はウィンドウの外で描くので、次は実際の画面と違う。

- UIKit を元にした部品（`List`・`TextField`・`Map` など）は描かれないか、空になる
- ウィジェットの背景（`containerBackground`）と、ロック画面の色づけは描かれない
- 起動時に登録するフォントは、テストの中では登録されないので出ない

これらは、シミュレーターで画面を開いて確かめる。動きは `ui-record` で確かめる。

## 出力の読み方

PNG は、確かめたい場合のものだけを読む。全部を読まない。直す前と後を比べる時は、同じ場合のファイルを並べて読む。

## 報告

人には、描いた場合の数と、確かめた見た目のずれを返す。直した時は、直す前と後の同じ場合を並べて示す。

## 制約

| 制約 | 中身 |
| --- | --- |
| 出力先 | 空のフォルダか、前に書いたフォルダ（`.ui-snapshot` がある）を渡す。ほかのフォルダは、中の PNG を消さないように `NG` で止まる |
| 写さないファイル | `.gitignore` で外すファイルは写しに無い。ビルドに要るファイルを外していると、描けない |
| 同時に走らせる | 同じリポジトリは 1 つずつ描く。描いている途中は、写しの横の `.lock` のフォルダで `NG` で止まる |
