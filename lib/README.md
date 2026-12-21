# lib

フック・スクリプト・スキルの入口から読まれる中身を置く。直す時の決まりは [development.md](../docs/config/development.md) にある。

## 🏷️ 名前の頭

直下には、持ち主が複数の共通の処理を置き、名前の頭でまとめる。持ち主が 1 つの中身は、1 本でも `<種類>/<持ち主>/` の子フォルダに置く。種類は、`bin`・`hooks`・`skills` のどれかにする。

| 名前の頭 | まとまり |
| --- | --- |
| `bin/config_audit/` | [config-audit.py](../bin/config-audit.py) だけが読む中身。`check_` で始まる関数が、検査として走る |
| `bin/config_install/` | [config-install.sh](../bin/config-install.sh) だけが読む中身 |
| `bin/docs_section/` | [docs-section.sh](../bin/docs-section.sh) だけが読む中身 |
| `build_` | ビルドと確認のログの読み方 |
| `code_` | コードのファイルの見分け方と、ブロックの切り出し |
| `docs_` | 文書の部品の書き出し |
| `hook_` | フックの共通の処理 |
| `hooks/code_design_check/` | [code-design-check.py](../dotclaude/hooks/code-design-check.py) だけが読む中身 |
| `hooks/docs_check/` | [docs-check.py](../dotclaude/hooks/docs-check.py) だけが読む中身 |
| `hooks/kotlin_layout_check/` | [kotlin-layout-check.py](../dotclaude/hooks/kotlin-layout-check.py) だけが読む中身。検査の Java のソースは `source/` に置く |
| `hooks/swift_layout_check/` | [swift-layout-check.py](../dotclaude/hooks/swift-layout-check.py) だけが読む中身。検査の Swift のパッケージは `package/` に置く |
| `kotlin_`・`shell_`・`store_`・`swift_` | その分類の共通の処理 |
| `md_` | Markdown の読み方 |
| `script_` | スクリプトの入口の共通の処理 |
| 無し | 分類をまたぐ共通の処理 |

## 📦 ファイル

使う所と関数の名前は、モジュールの名前を `git grep` で探す。

| ファイル | 中身 |
| --- | --- |
| [bin/config_audit/agents.py](bin/config_audit/agents.py) | エージェントと rules の検査 |
| [bin/config_audit/code.py](bin/config_audit/code.py) | シェルと Python の書き方、lib を読む行、bin の入口の検査 |
| [bin/config_audit/docs.py](bin/config_audit/docs.py) | README の形・リンク・パス・台帳・語の使い方・文書の決まりの検査 |
| [bin/config_audit/files.py](bin/config_audit/files.py) | 追跡しているファイルの一覧と読み込み、名前の付け方の表の読み方 |
| [bin/config_audit/layout.py](bin/config_audit/layout.py) | 置ける場所、分ける合図の上限、入れる処理の検査 |
| [bin/config_audit/names.py](bin/config_audit/names.py) | 名前の頭と動詞、lib の持ち主、環境変数、テストと対象の対応の検査 |
| [bin/config_audit/settings.py](bin/config_audit/settings.py) | settings のフックの呼び方と登録、許可とフックの並びの検査 |
| [bin/config_audit/skills.py](bin/config_audit/skills.py) | スキルの項目・節・参照先・許可と、使われていないスクリプトの検査 |
| [bin/config_audit/templates.py](bin/config_audit/templates.py) | ひな形が呼ぶファイル、置き換える印、ひな形の CLAUDE.md の検査 |
| [bin/config_install/settings.jq](bin/config_install/settings.jq) | 今の settings.json に、入れるフックと許可を混ぜた案を作る |
| [bin/docs_section/sections.py](bin/docs_section/sections.py) | 見出しを読み、節を切り出す |
| [build_log.sh](build_log.sh) | ビルドや確認のログから、エラーと失敗の行を重ねずに出す |
| [code_blocks.py](code_blocks.py) | インデントでブロックの終わりと文を切り出し、文の間の空行を確かめる |
| [code_comments.py](code_comments.py) | コメントの場所の集め方と、入れ子の `/* */` の数え方 |
| [code_files.py](code_files.py) | テストと道具のファイルの見分け、リポジトリの根 |
| [dates.py](dates.py) | 日本時間、月の形、月の範囲と前の月、記録の日時の月 |
| [docs_svg.py](docs_svg.py) | 文書の SVG に使う字体と、SVG の書き出し |
| [git.py](git.py) | タイムアウト付きの git、リポジトリの根、ワークツリーの置き場所 |
| [git.sh](git.sh) | リポジトリの根、ワークツリーの置き場所、ブランチと変えたファイルの調べ方 |
| [hook_baseline.py](hook_baseline.py) | アプリの基準線の読み書き、外れを見分ける鍵、基準線と比べた報告、並びの検査フックの共通の流れ |
| [hook_io.py](hook_io.py) | フックの入力の読み方、止め方と知らせ方、例外を受ける入口 |
| [hook_layout.py](hook_layout.py) | 並びの検査の実行ファイルを 200 本ずつ走らせ、外れの行を読む |
| [hook_messages.py](hook_messages.py) | フックが止める時の文の書き出し |
| [hook_state.py](hook_state.py) | 状態フォルダの場所と名前、セッションごとの鍵、古い状態ファイルの掃除 |
| [hooks/code_design_check/clones.py](hooks/code_design_check/clones.py) | 名前を伏せた行の形と、別のファイルと同じ形の検査 |
| [hooks/code_design_check/effect.py](hooks/code_design_check/effect.py) | 画面のファイルの見分けと、画面が始める `Task` の検査 |
| [hooks/code_design_check/files.py](hooks/code_design_check/files.py) | ファイルの大きさ・名前と型・フォルダの中の数・共通の部品の一覧の検査 |
| [hooks/code_design_check/flags.py](hooks/code_design_check/flags.py) | 入れ子の `State` と `Input` の、共通の部品で持つべき Bool の検査 |
| [hooks/code_design_check/modules.py](hooks/code_design_check/modules.py) | ファイルのモジュールと、そのモジュールが `input`・`dependencies` を持つモデルを置くかの見分け |
| [hooks/code_design_check/names.py](hooks/code_design_check/names.py) | 拡張の役割の語と、画面の部品の語尾の検査 |
| [hooks/code_design_check/shape.py](hooks/code_design_check/shape.py) | モデルの宣言（DB と時計の持ち方・`Input` と `dependencies` の見せる範囲）の検査 |
| [hooks/code_design_check/slots.py](hooks/code_design_check/slots.py) | 入れ子の `State` の枠の名前・型・書ける範囲、直下の裸の値と部品の型、`fields` の値の読み出しの検査 |
| [hooks/code_design_check/state.py](hooks/code_design_check/state.py) | モデルの状態の数・モデルの形・今の時刻の検査 |
| [hooks/code_design_check/view.py](hooks/code_design_check/view.py) | 画面の形（`@State`・`Layout`・Composable の中の状態）の検査 |
| [hooks/docs_check/advice.py](hooks/docs_check/advice.py) | 知らせるだけの検査（「の」の続き、大きさ） |
| [hooks/docs_check/headings.py](hooks/docs_check/headings.py) | 見出しと目次の検査 |
| [hooks/docs_check/marks.py](hooks/docs_check/marks.py) | decisions の理由と却下の表、取り消し線、文字の色の検査 |
| [hooks/docs_check/readability.py](hooks/docs_check/readability.py) | 読みやすさの検査（表の行の長さ、アラートの中の箇条書き、語の並べ方） |
| [hooks/docs_check/rows.py](hooks/docs_check/rows.py) | 文・箇条書き・表の行ごとの検査 |
| [hooks/kotlin_layout_check/runner.py](hooks/kotlin_layout_check/runner.py) | ktlint の jar に当てて検査のコマンドを組み、走らせて、外れの行を読む |
| [hooks/swift_layout_check/runner.py](hooks/swift_layout_check/runner.py) | 検査のコマンドを組み、走らせて、外れの行を読む |
| [kotlin_source.py](kotlin_source.py) | Kotlin のコードから、コメント・文字列・文字の中身を空白にし、コメントの場所を集める |
| [launchd.sh](launchd.sh) | 古いロックを消して取る処理と、launchd のエージェントを入れる処理 |
| [loader.py](loader.py) | claude-config の根と、場所を指して `.py` を読む処理 |
| [md_blocks.py](md_blocks.py) | Markdown の frontmatter、見出し、表、コードの囲み |
| [md_doc.py](md_doc.py) | 文書を行と種類に分けた形と、rules の表の読み方 |
| [script_io.py](script_io.py) | `NG` で止める入口、結果の行、引数の読み方、JSON の書き出し |
| [shell_source.py](shell_source.py) | シェルの行から、引用とヒアドキュメントを読み、コメントの始まりを見つける |
| [store_api.py](store_api.py) | App Store の検索とレビュー、App Store Connect API のキーと署名 |
| [swift_source.py](swift_source.py) | Swift のコードから、コメントと文字列の中身を空白にし、コメントの場所を集める |
| [transcripts.py](transcripts.py) | 会話の記録の読み方と、ある日時より後の記録の一覧 |
