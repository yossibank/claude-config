# tests

フックとスクリプトの振る舞いを確かめるテストを置く。動かし方と置き方は [testing.md](../docs/config/testing.md) にある。

## 🧪 テスト

テストは、対象の種類のフォルダに置く。名前は、対象の拡張子を除いた名前と同じである。

lib のテストは、専用のファイルを置かず、主な持ち主のテストに置く。

| lib | 置き場所 |
| --- | --- |
| `build_log.sh` | [store-release.sh](skills/store-release.sh) |
| `code_comments.py` | [code-comments-check.sh](hooks/code-comments-check.sh) |
| `docs_svg.py` | [docs-color-swatches.sh](bin/docs-color-swatches.sh) |
| `dotclaude/hooks/run.sh` | [rules-require-read.sh](hooks/rules-require-read.sh)・[config-install.sh](bin/config-install.sh) |
| `git.py`・`git.sh` | [pr-gate.sh](hooks/pr-gate.sh) |
| `hook_io.py` | [pr-gate.sh](hooks/pr-gate.sh)・[rules-require-read.sh](hooks/rules-require-read.sh) |
| `hook_layout.py` | [kotlin-layout-check.sh](hooks/kotlin-layout-check.sh) |
| `hook_state.py`・`transcripts.py` | [rules-require-read.sh](hooks/rules-require-read.sh) |
| `http_fixtures.sh` の確かめ | [store-release.sh](skills/store-release.sh) |
| `launchd.sh` | [disk-sweep.sh](bin/disk-sweep.sh) |
| `md_doc.py` | [docs-check.sh](hooks/docs-check.sh) |
| `script_io.py`・`store_api.py` | [store-reply.sh](skills/store-reply.sh) |

### フックのテスト

| テスト | 確かめること |
| --- | --- |
| [code-comments-check.sh](hooks/code-comments-check.sh) | コードと設定のコメントで止め、文字列・ヒアドキュメントの中と道具への指定は通すか。verify から呼ぶ時は NG で止めるか |
| [code-design-check.sh](hooks/code-design-check.sh) | 大きさ・名前・状態の数と、モデル・画面・部品の形と、同じ形の外れで止め、上限ちょうどとテストのファイルは通すか。verify から呼ぶ時は、外れと想定外の失敗を NG で止め、rules の例のコードは通すか |
| [ctx-limit-read.sh](hooks/ctx-limit-read.sh) | 大きいファイルを範囲なしで読む時だけ止めるか |
| [docs-check.sh](hooks/docs-check.sh) | 文書の決まりに外れた時に止め、合う時は通すか |
| [kotlin-layout-check.sh](hooks/kotlin-layout-check.sh) | 決まりの番号ごとに、外れで止め、決まりどおりの形は通すか。上限ちょうど・基準線・見ないフォルダの扱いと、`--fix` が外れを無くすか |
| [kotlin-style-check.sh](hooks/kotlin-style-check.sh) | 整形で直らない空行の外れで止め、文字列・文字・コメントの中は見ないか |
| [pr-gate.sh](hooks/pr-gate.sh) | 確認の記録が無い時や、確認の後に変えた時に push と PR を止めるか |
| [reply-require-japanese.sh](hooks/reply-require-japanese.sh) | 今のターンの英語の返事と途中の一言だけを止め、コード・短い英語・止めた後の 2 回目は通すか |
| [rules-detect-bash-edits.sh](hooks/rules-detect-bash-edits.sh) | Bash と git checkout での書き換えを見つけ、Edit・Write で変えたファイルを数えないか |
| [rules-require-read.sh](hooks/rules-require-read.sh) | 当たる rules を読む前の編集を止め、圧縮やサブエージェントでも数え違えないか |
| [shell-check.sh](hooks/shell-check.sh) | `.sh` の構文と、変数の直後の全角で止めるか |
| [swift-format.sh](hooks/swift-format.sh) | Mintfile に swiftformat がある時だけ走らせ、失敗で止めずに知らせるか |
| [swift-layout-check.sh](hooks/swift-layout-check.sh) | 決まりの番号ごとに、外れで止め、決まりどおりの形は通すか。上限ちょうど・基準線・見ないフォルダの扱いと、`--fix` が外れを無くすか |
| [swift-style-check.sh](hooks/swift-style-check.sh) | 整形で直らない改行・空行・`else if` の条件の数の外れで止め、文字列とコメントの中は見ないか |

### bin のテスト

| テスト | 確かめること |
| --- | --- |
| [config-audit.sh](bin/config-audit.sh) | わざと壊した写しで、config-audit が違反を見逃さないか |
| [config-install.sh](bin/config-install.sh) | 一時の HOME で、ほかのフックと実体を残して入れられるか |
| [disk-sweep.sh](bin/disk-sweep.sh) | 元の無いものと古い DeviceSupport を消し、使っているものを残すか。`--repo` の時と空きが少ない時だけ消すものを分け、plist を入れるか |
| [docs-color-swatches.sh](bin/docs-color-swatches.sh) | 引数の形を確かめ、ライトとダークの色見本の SVG を書くか |
| [docs-section.sh](bin/docs-section.sh) | 見出しの一覧と節を出せるか |
| [docs-tech-icons.sh](bin/docs-tech-icons.sh) | 引数の形を確かめ、アイコンを並べた SVG を書くか |
| [pr-merge.sh](bin/pr-merge.sh) | 番号の順にマージし、競合を解いて確認を通してから push するか。落ちた時・解けない時・テスト中・同じ中身の 2 回目に止めるか、ラベルの付け外しと plist を入れるか |

### スキルのテスト

| テスト | 確かめること |
| --- | --- |
| [app-init.sh](skills/app-init.sh) | ひな形の印を置き換え、一時のフォルダに新しいアプリを作れるか。作ったアプリが設計と書き方の検査を通り、code-screen で画面を足せるか |
| [app-plan.sh](skills/app-plan.sh) | 通信せずに、引数の NG と通信できない時の NG を出すか |
| [code-screen.sh](skills/code-screen.sh) | 画面のひな形を展開でき、展開したコードが設計と書き方の検査を通るか。Swift の非同期と同期の版が、仮のパッケージで `swift test` を通るか |
| [config-learn.sh](skills/config-learn.sh) | フックが止めた回数を数えられるか |
| [ctx-report.sh](skills/ctx-report.sh) | 作り物の会話の記録から、月ごとのトークンを数えられるか |
| [docs-polish.sh](skills/docs-polish.sh) | 文字だけが続く節を見つけ、表・図・コードの囲みのある節は通すか |
| [pr-create.sh](skills/pr-create.sh) | 偽の gh と作り物のリポジトリで、ワークツリー・重さ・確認・本文・出し方を決められるか |
| [pr-fix.sh](skills/pr-fix.sh) | 偽の gh で、直すものを集められるか |
| [pr-prune.sh](skills/pr-prune.sh) | 偽の gh と作り物のリポジトリで、片付けと付け替えができるか。掃除は disk-sweep.sh を呼んで行を出すか |
| [store-release.sh](skills/store-release.sh) | 掲載情報・申告・カスタムプロダクトページの案の誤りを、送る前に止めるか |
| [store-reply.sh](skills/store-reply.sh) | 通信せずに、返信済みの除外と `--dry-run` と送る JSON の形を確かめる |
| [store-report.sh](skills/store-report.sh) | 通信せずに、売上の表の集計、掲載から DL までの集計とグラフ、取れなかった数字の WARNING を出せるか。見返すページを書けるか |
| [ui-record.sh](skills/ui-record.sh) | 偽の ffmpeg と偽の xcrun で、コマ数と出力先を決められるか |
| [ui-snapshot.sh](skills/ui-snapshot.sh) | テストのターゲットを足せ、引数や出力先が違う時は走らせる前に NG にするか |

## 📦 共通の処理

テストが共通で使う処理は、[support/](support/) に置く。

| ファイル | 中身 |
| --- | --- |
| [support/assert.sh](support/assert.sh) | 一時のフォルダ、`OK`・`NG` の出し方、結果の数え方 |
| [support/fixtures.sh](support/fixtures.sh) | 作り物のリポジトリと、偽の gh・偽のコマンド |
| [support/hook_fixtures.sh](support/hook_fixtures.sh) | フックのテストの作り物のアプリと、入力の作り方 |
| [support/http_fixtures.sh](support/http_fixtures.sh) | 通信の境界を差し替える Python の部品と、偽の鍵 |
| [support/screen_package.sh](support/screen_package.sh) | 画面のひな形をコンパイルする、仮の Swift パッケージ。DB は非同期と同期の 2 通り |
