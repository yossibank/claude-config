# claude-config の確かめ方

> [!NOTE]
> claude-config を変えた時に通すコマンドと、テストの置き方が分かる。
> 名前とスクリプトの書き方は [development.md](development.md) にある。

## 🚀 動かし方

claude-config を変えたら、`make verify` を通す。

| コマンド | 確かめること |
| --- | --- |
| `make verify` | `make audit` と `make test` を順に走らせる |
| `make verify-docs` | `make audit` だけを走らせる。文書だけの差分の確認に、pr-create が使う |
| `make audit` | config-audit.py で、文書・名前・置き場所・書き方の決まり |
| `make test` | `tests/` の種類のフォルダの全部で、フックとスクリプトの振る舞い |
| `make test-<対象>` | 名前が `<対象>.sh` のテストだけ。`tests/` の種類のフォルダ（`hooks`・`bin`・`skills`）から探す |

> [!IMPORTANT]
> CI は、claude-config に置かない。アプリも CI を置かない（[ios-architecture.md](../app/ios-architecture.md#-テスト)）。PR は、手元の確認を通してから作る。

## 🧪 テスト

テストは、次の決まりで置く。

| 決まり | 中身 |
| --- | --- |
| 対象 | フックの `.py`、`bin/` のファイル、`scripts/` を持つスキル |
| 置き場所と名前 | `tests/<種類>/<対象>.sh` に置く。名前は、対象の拡張子を除いた名前にする |
| 種類 | 対象の置き場所に合わせて、`hooks`・`bin`・`skills` のどれかにする |
| 対応 | テストと対象が 1 対 1 でないと、config-audit が `NG` にする |
| 道具 | `rsync` と `jq` が要る。code-screen と swift-layout-check のテストは、`swift` も要る |
| Kotlin の道具 | kotlin-layout-check のテストは、`ktlint` と JDK も要る。JDK は `javac` を持つ Java 17 以上にする |
| 上限 | 上限のあるものは、上限ちょうどが通るテストも置く |
| lib のテスト | 専用のテストを置かず、主な持ち主のテストに置く。置き場所は [tests/README.md](../../tests/README.md) の表にある |
| 分離 | `assert.sh` が `CC_*` と `ASC_*` を消し、`LC_ALL=C`・`TZ=UTC` に固定する |
| HOME | 本物の `HOME` に書くテストは、各テストで差し替える。swift のビルドのキャッシュだけは本物を使う |
| ビルドの置き場 | code-screen のテストは、ビルドを次に置く。消してよい。`~/Library/Caches/claude-config-tests/` |
| 写し | config-audit のテストは、追跡中のファイル（`git ls-files -c`）の写しを検査する。新しいファイルは `git add` してから走らせる |
| 一覧 | テストと共通の処理の一覧は、[tests/README.md](../../tests/README.md) にある。テストを足したら、その表に行を足す |
