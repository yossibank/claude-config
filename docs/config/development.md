# claude-config を直す時の決まり

> [!NOTE]
> claude-config のフック・スクリプト・スキルを足したり直したりする時の決まりが分かる。
> 置き場所は [layout.md](layout.md)、確かめ方は [testing.md](testing.md) にある。

## 🏷️ 名前の付け方

名前は、頭に `<分類>-` を付けてそろえる。スキル・フック・rules・bin は、フォルダの中を名前の順に並べると分類ごとにまとまる。分類は、フォルダをまたいで同じ接頭語を使う。

| 対象 | 形 | 例 |
| --- | --- | --- |
| スキル | `<分類>-<すること>`。すること の代わりに名詞でもよい | `pr-create`、`ctx-report`、`code-screen`、`ui-snapshot` |
| フック（すること） | `<分類>-<すること>[-<対象>].py`、または `<分類>-<名詞>.py`。新しく足す時は、動詞を対象より先に置く | `rules-require-read.py`、`pr-gate.py` |
| フック（検査） | `<分類>[-<対象>]-check.py`。新しく足す時は、検査は末尾を `-check` にする | `docs-check.py`、`swift-style-check.py` |
| rules | `<分類>-<範囲>.md`。範囲は、言語・読み手・主題のどれか | `swift-core.md`、`code-comments.md` |
| bin | `<分類>-<すること、または名詞>.sh`・`.py` | `docs-section.sh`、`config-audit.py` |
| スキルのスクリプト | 動詞を先に、`<すること>[-<対象>]` | `check-listing.py`、`create-worktree.sh` |
| docs/ の文書 | 名詞の kebab-case の `.md`。主題を分ける時は、分けた文書のどれも `<主題>-<分類>.md` にする | `setup.md`、`enforcement-screens.md` |
| docs/app/ の文書 | `<機体>-<主題>.md`。別の機体の文書も、同じ形で並べる | `ios-naming.md`、`ios-architecture.md` |
| lib | 中身の名詞を `snake_case` にし、`.sh` も Python の import で読める形にそろえる。頭は [README](../../lib/README.md) の名前の頭の表から選び、分類をまたぐものには付けない | `hook_io.py`、`md_doc.py`、`build_log.sh` |
| lib の子フォルダ | `<種類>/<持ち主>` にし、持ち主の名前を `snake_case` にする。中のファイルは、頭を付けずに中身の名詞にする | `lib/bin/config_audit/names.py`、`lib/hooks/docs_check/rows.py` |
| tests/support | 中身の名詞を `snake_case` の `.sh` にする | `assert.sh`、`fixtures.sh` |
| エージェント | 役割の名詞（`-er`） | `explorer` |
| output style | 返す形の名詞 | `report.md` |
| 環境変数 | `CC_[<分類>_]<中身>`。分類は接頭語の表の名前を大文字にする | `CC_UI_DEVICE`、`CC_APPS_DIR` |
| ひな形の印（置き換える所） | `__<名前>__` にし、そのスキルの置き換えるスクリプトで置き換える。app-init は、`replace-placeholders.py` の tokens に入れる | `__App__`、`__Screen__` |
| ひな形の印（人が書く所） | `<中身>` にする | `<名前>` |
| 外の道具が読むファイル | 道具が決めた名前のままにし、この表の形にしない | `ios/license_plist.yml`、`store-release/templates/ja/*.txt` |

### 並べる順

表と一覧は、次の順に並べる。

| 対象 | 順 |
| --- | --- |
| 部品の一覧 | `components.md`・`hooks.md` と、`bin`・`lib`・`tests` の README の表は、名前の順。config-audit が見る |
| ほかの表と一覧 | 手順・段階・重さのように順に意味がある時は、その順。skills.md の表は使う順 |
| 許可（`dotclaude/settings.json`） | 道具の名前の順。同じ道具は、コマンドの名前と引数の順 |
| フック（`dotclaude/settings.json`） | イベントは処理の順（Pre → Post → Stop）、matcher と、その中のフックは名前の順。matcher の無い項目は先頭に置く |

### 接頭語の表

分類は、次の表から選ぶ。表に無い接頭語と使う所に合わない接頭語は、config-audit が `NG` にする。新しい分類が要る時は、仕組みでなく主題（扱うもの）の名前で行を足してから名前を付ける。

| 接頭語 | 分類 | 使う所 |
| --- | --- | --- |
| `app-` | 企画・立ち上げ | skills |
| `code-` | コード全般 | rules、skills、hooks |
| `config-` | claude-config 自体の手入れ | skills、bin |
| `ctx-` | 文脈とトークンの管理 | skills、hooks |
| `disk-` | ビルドで出たゴミの掃除 | bin |
| `docs-` | 文書 | rules、skills、hooks、bin |
| `kotlin-` | Kotlin | rules、hooks |
| `pr-` | PR | skills、hooks、bin |
| `reply-` | 人への返事の言葉と形 | hooks |
| `rules-` | rules を読ませる、rules を避けた書き換えを見つける | hooks |
| `shell-` | シェルスクリプト | hooks |
| `store-` | App Store への公開と数字 | skills |
| `swift-` | Swift | rules、hooks |
| `ui-` | 見た目と動きの確認 | skills |

### 動詞の表

スキルのスクリプトの頭の動詞は、次の表から選ぶ。表に無い動詞は config-audit が `NG` にするので、行を足してから名前を付ける。

| 動詞 | すること |
| --- | --- |
| `add` | 足す |
| `archive` | アーカイブを作る |
| `check` | 確かめる |
| `classify` | 分ける |
| `collect` | 手元の記録（会話の記録など）から集める |
| `count` | 数える |
| `create` | 作る |
| `fetch` | 外（App Store などの API）から取ってくる |
| `find` | 手元から合うものを 1 つ出す |
| `hash` | 指紋を取る |
| `prune` | 片付ける |
| `record` | 録る |
| `render` | 描く |
| `replace` | 置き換える |
| `route` | 振り分ける |
| `run` | 走らせる |
| `search` | 外の API に検索を頼み、合うものを並べる |
| `send` | 外に送る |
| `take` | 撮る |
| `tile` | 並べる |
| `wait` | 整うまで待つ |
| `write` | 書く |

### そろえる語

同じものを指す語は、次の表の左の語にそろえる。右の語は config-audit が `NG` にする。

| 使う語 | 使わない語 |
| --- | --- |
| ワークツリー | 作業場所 |
| commit | コミット |
| スキル | skill |
| 差分の重さ | 確認の重さ |
| そろえる | 揃える |
| 時 | とき |

## 📏 スクリプトの書き方

スクリプトは、読み込まれた時に何も実行せず、結果を同じ形で返す。`make verify` の config-audit が、外れた書き方を `NG` にする。

| 対象 | 決まり |
| --- | --- |
| Python | 処理は `main()` に入れ、末尾を `if __name__ == "__main__":` にする。呼び出しは `run_check`・`run_gate`・`run_hook`・`run_main` で包み、`assert` は使わない |
| シェル | スキルと `bin/` の `.sh` は、2 行目を `set -euo pipefail` にする。終了コードを受ける所は `\|\| status=$?` で受ける |
| 言語を混ぜない | `.sh`（テストも）の中に `python3 -c` を書かない。JSON は jq で読み、長い処理は `.py` に分ける |
| 結果 | 確かめるスクリプトは、stdout に `OK`・`NG` で始まる行で出す。失敗したら終了コード 1 で終える |
| データを返す | データを返すスクリプトは、成功した時は stdout にデータだけを出す。失敗した時は `NG` の行を出し、終了コード 1 で終える |
| 引数 | 足りない時は `[[ $# -ge N ]]` で確かめ、`NG` を出す。`${N:?}` は使わない |
| 知らせ | スクリプトの、失敗ではない知らせは stderr に出す |
| フック | 終了コード 2 で返す文は stderr に、JSON で返すものは stdout に出す。止めない知らせは、終了コード 0 の stderr が見えないので `notify` で出す |
| 共通の処理 | フックとスクリプトの共通の処理は `lib/` に置き、`sys.path.insert` か `source` で読む。ワークツリーの置き場所は lib にだけ書く |
| lib を読む行 | `.py` は、`realpath(__file__)` のフォルダから `lib` までたどる 1 行にそろえる。別の書き方は config-audit が `NG` にする |

### フックの登録

`dotclaude/settings.json` に登録する時は、次の決まりに従う。外れた書き方は、config-audit が `NG` にする。

| 対象 | 決まり |
| --- | --- |
| `if` | 検査のフックは `if` で拡張子を絞り、当たらないファイルでは起動しない。`Edit(//**/*.md)` は Write に当たらないので、`Write(//**/*.md)` も並べる |
| 編集の matcher | 編集を受けるフックの matcher は、`hook_io` の `FILE_EDIT_TOOLS` と同じ道具を並べる |

## 📦 共通の処理

フック・スクリプト・スキルの入口から読まれる中身は、`lib/` に置く。名前の頭のまとまりとファイルの一覧は、[lib/README.md](../../lib/README.md) にある。

| 決まり | 中身 |
| --- | --- |
| 持ち主が 1 つの中身 | 1 本でも、`lib/<種類>/<持ち主>/` に置く。`docs-section.sh` の中身は `lib/bin/docs_section/sections.py` になる |
| `lib/` の直下 | 持ち主が複数の中身だけを置く。持ち主の名前で始まるファイルは、config-audit が `NG` にする |
| 子フォルダの名前 | 種類は `bin`・`hooks`・`skills` のどれか、持ち主はその種類の名前にする。合わない子フォルダは、config-audit が `NG` にする |
| 一覧 | ファイルを足したら、[lib/README.md](../../lib/README.md) の表に行を足す。載っていないファイルは、config-audit が `NG` にする |

ほかのスキルのスクリプトは、持ち主のスキルに置いたまま、呼ぶ所に合わせた書き方で使う。

| 呼ぶ所 | 書き方 |
| --- | --- |
| スキル | `${CLAUDE_SKILL_DIR}/../<スキル>/scripts/` |
| フック | リポジトリの根からの `dotclaude/skills/<スキル>/scripts/` |

## 🪜 足し方

1. 置き場所を [置ける場所の表](layout.md#置ける場所の表) で確かめ、無ければ先に行を足す。
2. 名前の頭を [接頭語の表](#接頭語の表) で確かめる。スキルのスクリプトは、頭の動詞を [動詞の表](#動詞の表) で確かめる。
3. 1 番で決めた場所に本体を置く。フックは `dotclaude/settings.json` にも登録する。
4. `tests/<種類>/<名前>.sh` を足し、下の表の文書に行を足す。
5. [testing.md](testing.md#-動かし方) の `make verify` を通す。止める検査を足す時は、[止める検査の入れ方](#-止める検査の入れ方) の順で PR を分ける。

足したものは、次の文書の表に行を足す。

| 足したもの | 行を足す文書 |
| --- | --- |
| lib のファイル | [lib/README.md](../../lib/README.md) |
| テスト | [tests/README.md](../../tests/README.md) |
| 環境変数 | [components.md](../usage/components.md#-環境変数) |
| rules・output style・エージェント・bin | [components.md](../usage/components.md) |
| フック | [hooks.md](../usage/hooks.md) |
| スキル | [skills.md](../usage/skills.md)。使う順の図にも足す |

文書を足したり書き換えたりする時は、[docs-core](../../dotclaude/rules/docs-core.md)・[docs-human](../../dotclaude/rules/docs-human.md)・[docs-app](../../dotclaude/rules/docs-app.md) の決まりに従う。

## 🌿 止める検査の入れ方

アプリのリポジトリは、確かめる時に claude-config の検査を使う。新しく止める検査を 1 つの PR で入れると、アプリの今の中身が止まる。そのため、次の順に分けて入れる。

| 順 | PR | 中身 | アプリの外れ |
| :---: | --- | --- | --- |
| 1 | claude-config の許す PR | 新しい書き方を通す変更と、決まりの文書 | 増えない |
| 2 | アプリの PR | アプリを新しい書き方に直す。1 の検査で確かめる | 0 にする |
| 3 | claude-config の止める PR | 検査を足す。知らせるだけの検査を止めるに上げる時も、ここに置く | 増えない |

- 3 の PR の本文には、各アプリで流した外れの数を書く。
- 止める範囲を狭めるだけの直しは、分けずに 1 つの PR でよい。
- 書き方を変えない検査は、2 を飛ばしてよい。アプリの外れが 0 であることを 3 の本文に書く。
