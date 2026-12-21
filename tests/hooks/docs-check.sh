#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"
source "$(dirname "$0")/../support/hook_fixtures.sh"

doc_case() {
    hook_case docs-check "$1" "$2" "$work/docs-case/$3" "$4" "${5:-}"
}
mkdir -p "$work/docs-case/.git"
doc_case 0 "短い文は通る" README.md $'# t\n\n短い文である。'
doc_case 0 "直下ではない README には文の段落を書ける" sub/README.md $'# t\n\nあ。\n\n## 🚀 入れ方\n\n次のコマンドで入れる。'
doc_case 2 "コードも一文の字数に数える" README.md $'# t\n\n`/very/long/path/that/goes/on/and/on/and/on/and/on/x.sh` を走らせて結果を確かめる。' "60 字を超えている"
doc_case 0 "段落は 3 文ちょうどなら通る" README.md $'# t\n\n一つ目。二つ目。三つ目。'
doc_case 0 "一文は 60 字ちょうどなら通る" README.md $'# t\n\nあああああああああああああああああああああああああああああああああああああああああああああああああああああああああああ。'
doc_case 2 "一文が 61 字なら止める" README.md $'# t\n\nああああああああああああああああああああああああああああああああああああああああああああああああああああああああああああ。' "60 字"
doc_case 2 "段落は 3 文まで" README.md $'# t\n\n一つ目。二つ目。三つ目。四つ目。' "1 つの段落や項目は 3 文までにする"
doc_case 0 "一文の読点は 3 つまで通る" README.md $'# t\n\nあ、い、う、えを使う。'
doc_case 2 "一文の読点が 4 つあれば止める" README.md $'# t\n\nあ、い、う、え、おを使う。' "読点は 3 つまで"
doc_case 2 "表のセルは 2 文まで" README.md $'# t\n\n表は次のとおり。\n\n| a | b |\n| --- | --- |\n| x | 一つ。二つ。三つ。 |' "表のセルは 2 文までにする"
doc_case 2 "Claude が読む文書に絵文字を使わない" rules/x.md $'# t\n\n✅ 済んだ。' "Claude が読む文書に絵文字を使わない"
doc_case 0 "人が読む文書は表の絵文字を使える" README.md $'# t\n\n✅ 済んだ。'
doc_case 2 "人が読む文書でも表に無い絵文字は使わない" README.md $'# t\n\n🎉 済んだ。' "本文の絵文字は rules/docs-human.md の表にあるものだけを使う"
doc_case 2 "README の ## には絵文字を付ける" README.md $'# t\n\n## 🚀 入れ方\n\nあ。\n\n## 決まり\n\nい。' "人が読む文書の ## の見出しには、頭に絵文字を 1 つ付ける"
doc_case 2 "## の見出しの絵文字をそろえる" docs/x.md $'# t\n\n## 🚀 入れ方\n\nあ。\n\n## 決まり\n\nい。' "人が読む文書の ## の見出しには、頭に絵文字を 1 つ付ける"

note=$'# t\n\n> [!NOTE]\n> 分かる。\n'
shields='![Swift](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)'
icons='<img src="docs/images/tech.svg" alt="技術">'
doc_case 0 "README の節は全体像・実行環境・入れ方・文書の順" README.md $'# t\n\nあ。\n\n## 🗺️ 全体像\n\n![い](i.png)\n\n## 💻 実行環境\n\n![う](u.png)\n\n## 🚀 入れ方\n\n![え](e.png)\n\n## 📚 文書\n\n![お](o.png)'
doc_case 2 "README の文書の節を動かし方より前に置かない" README.md $'# t\n\nあ。\n\n## 📚 文書\n\nい。\n\n## 🚀 入れ方\n\nう。' "README の ## は"
doc_case 0 "README の機能の節は全体像の前に置ける" README.md $'# t\n\nあ。\n\n## ✨ 機能\n\n![い](i.png)\n\n## 🗺️ 全体像\n\n![う](u.png)'
doc_case 2 "README の機能の節を全体像より後に置かない" README.md $'# t\n\nあ。\n\n## 🗺️ 全体像\n\nい。\n\n## ✨ 機能\n\nう。' "README の ## は"
doc_case 0 "docs の冒頭に [!NOTE] を置けば通る" docs/x.md "$note"
doc_case 2 "docs の冒頭に [!NOTE] が無い" docs/x.md $'# t\n\n本文である。' "タイトルの直後に [!NOTE]"
doc_case 0 "親が違えば同じ名前の見出しを使える" docs/x.md "$note"$'\n## 🚀 入れ方\n\nい。\n\n### 手順\n\nう。\n\n## 🧪 確かめ方\n\nえ。\n\n### 手順\n\nお。'
doc_case 0 "README は見出しと小見出しの間の表を中身と数える" README.md $'# t\n\nあ。\n\n## 🚀 入れ方\n\n| a | b |\n| --- | --- |\n| x | y |\n\n### 手順\n\n![う](u.png)'
doc_case 2 "同じ親の下に同じ名前の見出しを置かない" README.md $'# t\n\nあ。\n\n## 🚀 入れ方\n\nい。\n\n### 手順\n\nう。\n\n### 手順\n\nえ。' "同じ名前の見出し"
doc_case 0 "見出しの絵文字が表にあれば通る" docs/x.md "$note"$'\n## 🪟 ウィジェット\n\nあ。'
doc_case 2 "見出しの絵文字が表に無い" docs/x.md "$note"$'\n## 🎉 祝い\n\nあ。' "表から選ぶ"
doc_case 0 "太字は 1 節に 1 か所" docs/x.md "$note"$'\n## 🚀 入れ方\n\n**一つ**だけ。\n\n## 🧪 確かめ方\n\n**一つ**だけ。'
doc_case 2 "太字を 1 節に 2 か所使わない" docs/x.md "$note"$'\n## 🚀 入れ方\n\n**一つ**と**二つ**。' "太字は 1 節に 1 か所"
doc_case 0 "冒頭の [!NOTE] とほかのアラート 1 つは通る" docs/x.md "$note"$'\n> [!WARNING]\n> 危ない。'
doc_case 2 "アラートを 1 節に 2 つ使わない" docs/x.md "$note"$'\n## 🚀 入れ方\n\n> [!TIP]\n> こつ。\n\n> [!WARNING]\n> 危ない。' "1 節に 1 つまで"
doc_case 0 "GitHub のアラートは通る" docs/x.md "$note"$'\n## 🚀 入れ方\n\n> [!CAUTION]\n> 戻せない。'
doc_case 2 "GitHub に無いアラートを使わない" docs/x.md "$note"$'\n## 🚀 入れ方\n\n> [!DANGER]\n> 危ない。' "だけを使う（DANGER）"
doc_case 0 "言語の付いたコードブロックは通る" README.md $'# t\n\nあ。\n\n```sh\nls\n```'
doc_case 2 "コードブロックに言語を付ける" README.md $'# t\n\nあ。\n\n```\nls\n```' "言語を付ける"
long='これは一文が長すぎる文になっていて、六十字を超えているはずなので、本来なら止まるべきである文であるかを確かめる長い文である。'
doc_case 2 "チルダの囲みの中のバッククォートで囲みを数え違えない" docs/x.md "$note"$'\n~~~text\n```swift\n~~~\n\n'"$long" "一文が 60 字を超えている"
doc_case 0 "4 つのバッククォートの囲みの中の 3 つは囲みを閉じない" docs/x.md "$note"$'\n````markdown\n```swift\n'"$long"$'\n```\n````'
doc_case 0 "名前だけのフォルダの木は通る" README.md $'# t\n\nあ。\n\n```text\na/\n├── b/\n└── c.md\n```'
doc_case 2 "フォルダの木に説明を書かない" README.md $'# t\n\nあ。\n\n```text\na/\n├── b/  # 部品\n└── c.md\n```' "名前だけを書く"
doc_case 0 "本文の中のページ内リンクは目次にしない" README.md $'# t\n\nあ。\n\n- [入れ方](#入れ方)\n- りんご\n- みかん'
doc_case 2 "手で目次を書かない" README.md $'# t\n\nあ。\n\n- [入れ方](#入れ方)\n- [決まり](#決まり)' "目次は GitHub が作る"
doc_case 0 "技術のアイコンの SVG は置ける" README.md $'# t\n\nあ。\n\n'"$icons"
doc_case 2 "README に shields.io のバッジを使わない" README.md $'# t\n\nあ。\n\n'"$shields" "shields.io のバッジは使わない"
doc_case 2 "README にアラートを使わない" README.md $'# t\n\nあ。\n\n## 🚀 入れ方\n\n> [!NOTE]\n> 要る。' "README にはアラートを使わない"
doc_case 2 "README の節に文の段落を書かない" README.md $'# t\n\nあ。\n\n## 🚀 入れ方\n\n次のコマンドで入れる。' "文の段落を書かない"
doc_case 0 "README の節に画像を並べる HTML の表は置ける" README.md $'# t\n\nあ。\n\n## ✨ 機能\n\n<table>\n<tr><th>ホーム</th><th>記録</th></tr>\n<tr>\n<td><img src="a.png" width="200" alt="ホームを見る"></td>\n</tr>\n</table>'
doc_case 2 "README の HTML の表の外の文は止める" README.md $'# t\n\nあ。\n\n## ✨ 機能\n\n<p>次のコマンドで入れる。</p>' "文の段落を書かない"
doc_case 0 "README の節にリンクだけの行と箇条書きは置ける" README.md $'# t\n\nあ。\n\n## 📚 文書\n\n[a](a.md) ・ [b](b.md)\n\n- りんご\n- みかん\n- ぶどう'
doc_case 0 "Claude が読む文書の短いコードは通る" rules/x.md $'# t\n\nあ。\n\n`git log` で見る。'
doc_case 2 "Claude が読む文書の文の中に長いコマンドを書かない" rules/x.md $'# t\n\nあ。\n\n- `git log --oneline --graph a..b -- x y z w` を走らせる。' "長いコマンドを書かない"
doc_case 2 "Claude が読む文書のタイトルの直後に 1 文を書く" rules/x.md $'# t\n\n- 項目である。' "タイトルの直後に、何があるかを 1 文"
doc_case 0 "コマンドではない長いコード片は止めない" rules/x.md $'# t\n\nあ。\n\n- 向きは `App → Feature → Service → FeatureView → CoreUI` である。\n- `#expect(actual == expected, "ずれている時の説明")` で比べる。\n- 三つ目である。'
doc_case 0 "語句だけの一覧は句点を付けなくてよい" README.md $'# t\n\nあ。\n\n- りんご\n- みかん\n- ぶどう'
doc_case 0 "「」の中の句点は文の中の句点に数えない" README.md $'# t\n\nあ。\n\n- 「。」の使い方\n- りんご\n- みかん'
doc_case 2 "中に句点がある項目は末尾も句点で終える" README.md $'# t\n\nあ。\n\n- 一つ目。二つ目' "末尾も「。」"
doc_case 2 "1 つの一覧の中で文末をそろえる" README.md $'# t\n\nあ。\n\n- 文である。\n- 語句' "文末をそろえる"
doc_case 0 "入れ子の一覧は親と別に文末をそろえる" README.md $'# t\n\nあ。\n\n1. 手順である。\n   - 語句\n   - 語句\n   - 語句\n2. 次の手順である。'
doc_case 2 "パスで始まる長いコマンドは止める" rules/x.md $'# t\n\nあ。\n\n- `~/Applications/AI/claude-config/bin/docs-section.sh <file>` を使う。' "長いコマンドを書かない"
doc_case 0 "README と docs の外は ## の絵文字を表から選ばせない" .github/pull_request_template.md $'## 👀 見どころ\n\nあ。\n\n## 🔗 関連\n\nい。'
doc_case 2 "タイトルの直後が画像だけなら 1 文と数えない" README.md $'# t\n\n'"$icons"$'\n\nあ。' "タイトルの直後に、何があるかを 1 文"
doc_case 0 "空白を含むファイル名は木の説明にしない" docs/x.md "$note"$'\n```text\nApp/\n├── My File.swift\n└── b.swift\n```'
doc_case 2 "text 以外の囲みのフォルダの木も見る" docs/x.md "$note"$'\n```sh\nApp/\n├── Sources   # 説明\n```' "名前だけを書く"
doc_case 2 "docs にも shields.io のバッジを使わない" docs/x.md "$note"$'\n'"$shields" "shields.io のバッジは使わない"
doc_case 0 "節の中のページ内リンクの一覧は目次にしない" docs/x.md "$note"$'\n## 📚 文書\n\n関係する節を次に置く。\n\n- [入れ方](#入れ方)\n- [使い方](#使い方)\n- [直し方](#直し方)'
doc_case 0 "小文字のアラートも種類を見分ける" docs/x.md $'# t\n\n> [!note]\n> 分かる。'
doc_case 2 "節の名前を並べた文は目次として止める" rules/x.md $'# t\n\n画面・文字・色・ほかの決まりがある。\n\n## 画面\n\nう。\n\n## 文字\n\nえ。\n\n## 色\n\nお。' "節の名前を並べた文は目次になる"
doc_case 0 "節の名前を 2 つ含む文は目次にしない" rules/x.md $'# t\n\n画面と文字を決める。\n\n## 画面\n\nう。\n\n## 文字\n\nえ。\n\n## 色\n\nお。'
doc_case 2 "節の名前を並べた表は目次として止める" rules/x.md $'# t\n\n決まり。\n\n| 節 | 決めること |\n| --- | --- |\n| 画面 | あ |\n| 文字 | い |\n\n## 画面\n\nう。\n\n## 文字\n\nえ。' "節の名前を並べた表は目次になる"
doc_case 0 "節の名前と一部だけ重なる表は止めない" rules/x.md $'# t\n\n決まり。\n\n| 節 | 決めること |\n| --- | --- |\n| 画面 | あ |\n| 色 | い |\n\n## 画面\n\nう。'
doc_case 0 "節の名前で属性を比べる 3 列の表は止めない" rules/x.md $'# t\n\n比べる。\n\n| 画面 | タブ | 会員 |\n| --- | --- | --- |\n| ホーム | 1 | 全員 |\n| 設定 | 4 | 全員 |\n\n## ホーム\n\nう。\n\n## 設定\n\nえ。'
doc_case 2 "## の見出しに同じ絵文字を 2 度使わない" README.md $'# t\n\n## 🚀 入れ方\n\nあ。\n\n## 🚀 使い方\n\nい。' "同じ絵文字を 2 度使わない（🚀）"
doc_case 2 "2 列の表の 1 列目に同じ値を繰り返さない" rules/x.md $'# t\n\n決まりは次のとおり。\n\n| 場面 | 決まり |\n| --- | --- |\n| 作る時 | あ |\n| 作る時 | い |' "1 列目に同じ値を繰り返さない（作る時）"
doc_case 2 "表の 1 列目の \\| は、指摘の文に元のまま出す" rules/x.md $'# t\n\n決まりは次のとおり。\n\n| 場面 | 決まり |\n| --- | --- |\n| a\\|b | あ |\n| a\\|b | い |' "1 列目に同じ値を繰り返さない（a\\|b）"
doc_case 0 "決定の文書は理由の行を重ねてよい" docs/decisions/x.md "$note"$'\n## 📏 保存\n\n**決定：保存する。**\n\n| 項目 | 内容 |\n| --- | --- |\n| 💡 理由 | あ |\n| 💡 理由 | い |'
doc_case 0 "条件を組み合わせる 3 列の表は 1 列目が重なってよい" rules/x.md $'# t\n\n案は次のとおり。\n\n| 決まり | 回数 | 案 |\n| --- | --- | --- |\n| 無い | 2 回 | 足す |\n| 無い | 1 回 | 待つ |'
doc_case 0 "別の表なら 1 列目が同じでもよい" rules/x.md $'# t\n\n一つ目の表。\n\n| a | b |\n| --- | --- |\n| x | 1 |\n\n二つ目の表。\n\n| a | b |\n| --- | --- |\n| x | 2 |'

doc_case 2 "箇条書きを 1 項目に使わない" rules/x.md $'# t\n\nあ。\n\n- 一つだけの項目である。' "箇条書きを 1 項目に使わない"
doc_case 2 "箇条書きを 2 項目に使わない" README.md $'# t\n\nあ。\n\n- りんご\n- みかん' "箇条書きを 2 項目に使わない"
doc_case 2 "入れ子の 2 項目の箇条書きも止める" rules/x.md $'# t\n\nあ。\n\n1. 手順である。\n   - 語句\n   - 語句\n2. 次の手順である。' "箇条書きを 2 項目に使わない"
doc_case 0 "空行を挟んだ 3 項目の箇条書きは通る" README.md $'# t\n\nあ。\n\n- りんご\n\n- みかん\n\n- ぶどう'
doc_case 0 "番号付きの手順は 2 項目でも通る" rules/x.md $'# t\n\nあ。\n\n1. 手順である。\n2. 次の手順である。'
doc_case 0 "チェックリストは 1 項目でも通る" README.md $'# t\n\nあ。\n\n- [ ] 確かめる'
doc_case 2 "冒頭の [!NOTE] を 4 行にしない" docs/x.md $'# t\n\n> [!NOTE]\n> 一つ。\n> 二つ。\n> 三つ。\n> 四つ。' "冒頭の [!NOTE] は 3 行まで"
doc_case 0 "冒頭の [!NOTE] は 3 行まで書ける" docs/x.md $'# t\n\n> [!NOTE]\n> 一つ。\n> 二つ。\n> 三つ。'
doc_case 2 "敬体の文を書かない" rules/x.md $'# t\n\n設定を読みます。' "敬体"
doc_case 2 "表のセルの敬体も止める" README.md $'# t\n\nあ。\n\n| a | b |\n| --- | --- |\n| x | 使えます |' "敬体"
doc_case 2 "表のセルの \\| で分けず、一文の長さを見る" README.md "# t"$'\n\nあ。\n\n| a | b |\n| --- | --- |\n| x | ああああああああああああああああああああああああああああああああああああ\\|ああああああああああああああああああああああああああああああああああああ。 |' "一文が 60 字を超えている"
doc_case 0 "コードの囲み・引用・インラインコードの敬体は止めない" rules/x.md $'# t\n\n`返します。` を出す。\n\n> 送ります。\n\n```text\nありがとうございます。\n```'
doc_case 0 "「でした」で終わる常体は止めない" rules/x.md $'# t\n\n広い探索を自分でした。'

doc_case 0 "項目の下の字下げした段落とコードの囲みで一覧を切らない" README.md $'# t\n\nあ。\n\n- 一つ目\n\n  補足。\n\n  ```sh\n  ls\n  ```\n\n- 二つ目\n- 三つ目'
doc_case 0 "冒頭の [!NOTE] のリンクだけの行は数えない" docs/x.md $'# t\n\n> [!NOTE]\n> 一つ。\n> 二つ。\n> 三つ。\n> [README](../README.md)・[開発](development.md)'
doc_case 2 "冒頭の [!NOTE] のリンクを含む文は数える" docs/x.md $'# t\n\n> [!NOTE]\n> 一つ。\n> 二つ。\n> 三つ。\n> 詳しくは [README](../README.md) にある。' "冒頭の [!NOTE] は 3 行まで"
doc_case 0 "引き継ぎのメモは見ない" .claude/handoff.md $'# t\n\n- 目的：直す'
out=$(py_test "$work/docs-case/.claude/handoff.md" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
print(load_hook("docs-check").check(sys.argv[2]))
EOF
)
match "docs-check: Bash で書いた引き継ぎのメモも check で見ない" "$out" "\[\]"
doc_case 0 "「ます」で終わる常体の動詞は止めない" rules/x.md $'# t\n\n人を励ます。眠気を醒ます。人をだます。\n\n子をはげます。'
doc_case 2 "「上げます」は敬体として止める" rules/x.md $'# t\n\n値を上げます。' "敬体"

doc_case 2 "一覧の前置きに項目の数を書かない" README.md $'# t\n\n果物は 3 種類ある。\n\n- りんご\n- みかん\n- ぶどう' "一覧の前置きに項目の数を書かない"
doc_case 0 "数を書かない一覧の前置きは通る" README.md $'# t\n\n果物は次のとおり。\n\n- りんご\n- みかん\n- ぶどう'
doc_case 2 "使ってよい HTML ではないタグを使わない" README.md $'# t\n\nあ。\n\n<div>い。</div>' "使ってよい HTML ではない（<div>）"
doc_case 0 "README は決まった HTML のタグを使える" README.md $'# t\n\nあ。\n\n<details>\n<summary>開く</summary>\n\nい。\n\n</details>'
doc_case 2 "斜体を使わない" README.md $'# t\n\n*強調* した。' "斜体を使わない"
doc_case 0 "太字は斜体に数えない" README.md $'# t\n\n**強調** した。'
doc_case 2 "日本語と英数字の間に半角スペースを入れる" README.md $'# t\n\nGitを使う。' "半角スペースを入れる"
doc_case 0 "日本語と英数字の間に半角スペースがあれば通る" README.md $'# t\n\nGit を使う。'
big=$(printf '%016000d' 0)
doc_case 2 "docs の 1 ファイルを 15KB より大きくしない" docs/x.md "$note"$'\n```text\n'"$big"$'\n```' "15KB を超えている"
doc_case 0 "docs の外のファイルは 15KB を超えてもよい" README.md $'# t\n\nあ。\n\n```text\n'"$big"$'\n```'
empty_size=$(printf '%s\n' "$note"$'\n```text\n\n```' | wc -c | tr -d ' ')
limit=$(printf '%0*d' $((15000 - empty_size)) 0)
doc_case 0 "docs の 1 ファイルは 15_000 バイトちょうどなら通る" docs/x.md "$note"$'\n```text\n'"$limit"$'\n```'
doc_case 2 "docs の 1 ファイルが 15_001 バイトなら止める" docs/x.md "$note"$'\n```text\n'"${limit}0"$'\n```' "15KB を超えている"

doc_case 2 "docs の ## には絵文字を付ける" docs/x.md "$note"$'\n## 入れ方\n\nあ。' "頭に絵文字を 1 つ付ける"
doc_case 0 "節の多い decisions は ## の絵文字を付けないでそろえてよい" docs/decisions/x.md "$note"$'\n## 入れ方\n\nあ。\n\n## 使い方\n\nい。'

cell=$(printf 'あ%.0s' {1..55})
doc_case 2 "表の 1 行が 200 字を超えれば止める" rules/x.md $'# t\n\nあ。\n\n| a | b | c | d | e |\n| --- | --- | --- | --- | --- |\n| x | '"$cell | $cell | $cell | $cell |" "200 字を超えている"
doc_case 0 "表の 1 行が 200 字までなら通る" rules/x.md $'# t\n\nあ。\n\n| a | b | c | d |\n| --- | --- | --- | --- |\n| x | '"$cell | $cell | $cell |"
cell50=$(printf 'あ%.0s' {1..50})
doc_case 0 "表の 1 行が 200 字ちょうどなら通る" rules/x.md $'# t\n\nあ。\n\n| a | b | c | d |\n| --- | --- | --- | --- |\n| '"$cell50 | $cell50 | $cell50 | $cell50 |"
doc_case 2 "表の 1 行が 201 字なら止める" rules/x.md $'# t\n\nあ。\n\n| a | b | c | d |\n| --- | --- | --- | --- |\n| '"$cell50 | $cell50 | $cell50 | ${cell50}あ |" "表の 1 行が 200 字を超えている（201 字）"
doc_case 2 "1 つのセルのリンクが 4 つなら止める" rules/x.md $'# t\n\nあ。\n\n| a | b |\n| --- | --- |\n| x | [a](a.md)・[b](b.md)・[c](c.md)・[d](d.md) |' "リンクは 3 つまで"
doc_case 0 "1 つのセルのリンクが 3 つなら通る" rules/x.md $'# t\n\nあ。\n\n| a | b |\n| --- | --- |\n| x | [a](a.md)・[b](b.md)・[c](c.md) |'
items=$'> - 一\n> - 二\n> - 三\n> - 四\n> - 五\n> - 六\n> - 七\n> - 八'
doc_case 2 "アラートの中の 9 項目の箇条書きを止める" rules/x.md $'# t\n\nあ。\n\n> [!IMPORTANT]\n'"$items"$'\n> - 九' "8 項目までにする（9 項目）"
doc_case 0 "アラートの中の 8 項目の箇条書きは通る" rules/x.md $'# t\n\nあ。\n\n> [!IMPORTANT]\n'"$items"$'\n\n> 引用\n> - 九'
doc_case 2 "句点の無い項目の読点が 4 つなら止める" rules/x.md $'# t\n\nあ。\n\n- あ、い、う、え、お\n- か\n- き' "句点の無い項目やセルも、読点は 3 つまで"
doc_case 2 "句点の無い表のセルの読点も数える" README.md $'# t\n\n表は次のとおり。\n\n| a | b |\n| --- | --- |\n| x | あ、い、う、え、お |' "句点の無い項目やセルも、読点は 3 つまで"
doc_case 0 "句点の無い項目の読点が 3 つなら通る" rules/x.md $'# t\n\nあ。\n\n- あ、い、う、え\n- か\n- き'
doc_case 2 "「・」で 7 語を並べれば止める" rules/x.md $'# t\n\nあ・い・う・え・お・か・きを使う。' "6 つまでにする（7 語）"
doc_case 0 "「・」で 6 語までなら通る" rules/x.md $'# t\n\nあ・い・う・え・お・かを使う。'
doc_case 2 "2 列の表の 1 列目の頭に同じコードが続けば止める" rules/x.md $'# t\n\nあ。\n\n| a | b |\n| --- | --- |\n| `make` の検査 | 1 |\n| `make` の整形 | 2 |' "同じコードを続けない（\`make\`）"
doc_case 0 "1 列目の頭のコードが違えば通る" rules/x.md $'# t\n\nあ。\n\n| a | b |\n| --- | --- |\n| `make` の検査 | 1 |\n| `git` の整形 | 2 |'
doc_case 0 "決定の文書は 1 列目の頭のコードを見ない" docs/decisions/x.md "$note"$'\n## 📏 保存\n\nあ。\n\n| a | b |\n| --- | --- |\n| `make` の検査 | 1 |\n| `make` の整形 | 2 |'

decision=$'**決定：保存する。**\n\n| 項目 | 内容 |\n| :---: | --- |\n| 💡 理由 | 速い |'
doc_case 0 "理由と却下の表は通る" docs/decisions/x.md "$note"$'\n## 保存\n\n'"$decision"$'\n| ❌ 却下 | ~~毎回読む~~ 遅い |\n| ❌ 却下 | ~~書かない~~ 消える |'
doc_case 2 "却下の行に取り消し線の案が無ければ止める" docs/decisions/x.md "$note"$'\n## 保存\n\n'"$decision"$'\n| ❌ 却下 | 毎回読む（遅い） |' "~~案の名前~~ 却下の理由"
doc_case 2 "却下の行に理由が無ければ止める" docs/decisions/x.md "$note"$'\n## 保存\n\n'"$decision"$'\n| ❌ 却下 | ~~毎回読む~~ |' "~~案の名前~~ 却下の理由"
doc_case 2 "却下の行に案を 2 つ書かない" docs/decisions/x.md "$note"$'\n## 保存\n\n'"$decision"$'\n| ❌ 却下 | ~~毎回読む~~ 遅い。~~書かない~~ 消える |' "案を 1 つだけ書く"
doc_case 2 "理由の行を却下の行より後に置かない" docs/decisions/x.md "$note"$'\n## 保存\n\n| 項目 | 内容 |\n| :---: | --- |\n| ❌ 却下 | ~~毎回読む~~ 遅い |\n| 💡 理由 | 速い |' "理由の行は、却下の行より前"
doc_case 2 "理由の行の 1 列目に絵文字を付ける" docs/decisions/x.md "$note"$'\n## 保存\n\n| 項目 | 内容 |\n| --- | --- |\n| 理由 | 速い |' "1 列目は \`💡 理由\`"
doc_case 2 "却下の行の 1 列目を別の言葉にしない" docs/decisions/x.md "$note"$'\n## 保存\n\n'"$decision"$'\n| ❌ 却下した案 | ~~毎回読む~~ 遅い |' "（❌ 却下した案）"
doc_case 0 "決定の文書の外は理由の行の形を見ない" docs/x.md "$note"$'\n## 📏 保存\n\n| 項目 | 内容 |\n| --- | --- |\n| 理由 | 速い |'
doc_case 2 "却下の行のほかに取り消し線を引かない" docs/x.md "$note"$'\n~~古い~~ 新しい。' "取り消し線は、decisions の却下の行"
doc_case 2 "決定の文書の理由の行にも取り消し線を引かない" docs/decisions/x.md "$note"$'\n## 保存\n\n| 項目 | 内容 |\n| :---: | --- |\n| 💡 理由 | ~~遅い~~ 速い |' "取り消し線は、decisions の却下の行"
doc_case 0 "コードの中の取り消し線は見ない" rules/x.md $'# t\n\n`~~案~~` と書く。'
doc_case 2 "文字の色を使わない" docs/x.md "$note"$'\n$\\color{red}{赤}$ である。' "文字の色"
doc_case 2 "_ の斜体も使わない" docs/x.md "$note"$'\n_強調_ した。' "斜体を使わない"
doc_case 0 "本文の絵文字の表の決定の絵文字は通る" docs/x.md "$note"$'\n| 決めたこと | 文書 |\n| --- | --- |\n| 📌 保存する | a |'
doc_case 0 "人が読む文書は <kbd> を使える" spec/x.md "$note"$'\n<kbd>7</kbd> と <kbd>⌫</kbd> を押す。'
doc_case 2 "Claude が読む文書に <kbd> を使わない" rules/x.md $'# t\n\n<kbd>7</kbd> を押す。' "使ってよい HTML ではない（<kbd>）"
doc_case 0 "diff のブロックは通る" rules/x.md $'# t\n\nあ。\n\n```diff\n- 古い 名前,を、並べた、長い、行\n+ 新しい\n```'
doc_case 0 "数式のブロックは文として数えない" docs/x.md "$note"$'\n$$\\text{純資産} = \\text{手元のお金} + \\text{投資} - \\text{借入} + \\text{とても長い語をここに並べる}_{1}$$\n\n$$\na_{1} + b_{2} = \\text{とても長い式をここに書いて六十字を超えるかどうかを確かめるための長い式の文字列である}\n$$\n\n数式の後の文。'
doc_case 0 "脚注は通る" docs/x.md "$note"$'\n本文である[^1]。\n\n[^1]: 出典である。'
doc_case 0 "チェックボックスは通る" docs/x.md "$note"$'\n- [x] 済んだ作業\n- [ ] 残りの作業'
doc_case 0 "列のそろえは通る" docs/x.md "$note"$'\n| 状態 | 金額 |\n| :---: | ---: |\n| ✅ 完了 | 1,000 |'

advice_case() {
    local hit=$1 label=$2 path="$work/docs-case/$3" text=$4 want=$5 out
    mkdir -p "$(dirname "$path")"
    printf '%s\n' "$text" >"$path"
    if [[ $hit == 1 ]]; then
        run docs-check 0 "docs-check: $label" "$(file_call "$path")" "$want"
    else
        out=$(file_call "$path" | bash "$hooks" docs-check 2>&1)
        match "docs-check: ${label}（終了コード 0）" "$?" 0
        refute "docs-check: ${label}（知らせない）" grep -qF "$want" <<<"$out"
    fi
}
advice_case 1 "「の」が 4 回続けば知らせる" rules/x.md $'# t\n\n引数の写しのパッケージのフォルダの中を書き換える。' "「の」を 4 回以上続けない"
advice_case 0 "「・」や「と」で区切った「の」は続きに数えない" rules/x.md $'# t\n\n画面の言葉・文書の言葉と、コードの型の名前を使う。' "「の」を 4 回以上続けない"
advice_case 0 "「なの」は「の」に数えない" rules/x.md $'# t\n\n行の順が縦の順と同じなのかを見る。' "「の」を 4 回以上続けない"
near=$(printf '%014000d' 0)
advice_case 1 "docs の 1 ファイルが上限の 9 割を超えれば知らせる" docs/x.md "$note"$'\n```text\n'"$near"$'\n```' "9 割を超えた"
advice_case 0 "docs の外のファイルは 9 割を超えても知らせない" README.md $'# t\n\nあ。\n\n```text\n'"$near"$'\n```' "9 割を超えた"
chain=$'# t\n\n引数の写しのパッケージのフォルダの中を書き換える。\n'
printf '%s' "$chain" >"$work/docs-case/rules/x.md"
out=$(file_call "$work/docs-case/rules/x.md" | bash "$hooks" docs-check 2>/dev/null)
match "docs-check: 知らせる文は Claude にも additionalContext で渡す" "$out" '*"additionalContext": "文書の読みやすさで*'
hook_case docs-check 2 "止める箇所がある時は、知らせる文も止める文に添える" "$work/docs-case/rules/x.md" $'# t\n\n設定を読みます。引数の写しのパッケージのフォルダの中を書き換える。' "知らせるだけで、止めない"
printf '%s' "$chain" >"$work/docs-case/rules/x.md"
out=$(python3 -I "$root/dotclaude/hooks/docs-check.py" "$work/docs-case/rules/x.md" 2>&1)
match "docs-check: 引数でファイルを渡した時は、知らせる文を JSON にしない" "$out" "文書の読みやすさで*rules/x.md:3: 「の」を*"

if [[ $(id -u) != 0 ]]; then
    printf '# t\n\nあ。\n' >"$work/unreadable.md"
    chmod 000 "$work/unreadable.md"
    run docs-check 0 "docs-check: 読めないファイルは、落ちずに知らせて通す" "$(file_call "$work/unreadable.md")"
    out=$(file_call "$work/unreadable.md" | bash "$hooks" docs-check 2>&1)
    match "docs-check: 読めないファイルは systemMessage で理由を知らせる" "$out" '{"systemMessage": "docs-check が想定外の失敗で確かめられなかった（'*
fi
out=$(py_test "$work/docs-case/README.md" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
import md_doc
md_doc.RULES = ["/nonexistent/docs-core.md"]
hook = load_hook("docs-check")
hook.target_paths = lambda suffix: [sys.argv[2]]
hook.main()
EOF
)
match "docs-check: rules の表が読めない時は、検査を飛ばしたと systemMessage で知らせる" "$out" '*"systemMessage": "docs-check: /nonexistent/docs-core.md を読めない*'


out=$(py_test <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
import md_doc

print(md_doc.title_of("## 🚀 入れ方"), "|", md_doc.title_of("# 題"))
print(md_doc.bare("🗺\ufe0f") == "🗺")
print(md_doc.without_links("[名前](a.md) と <!-- c --> 終わり"))
print([md_doc.kind(text) for text in ["", "# a", "| a |", "- a", "1. a", "> a", "あ。"]])
lines = ["---", "title: x", "---", "# t", "", "本文。", "```sh", "ls", "```", "- 項目"]
print([(row.number, row.what) for row in md_doc.rows_of(lines)])
print([row.what for row in md_doc.rows_of(["$$a$$", "$$", "b", "$$", "c。", "```text", "$$", "```"])])
print([row.what for row in md_doc.rows_of(["$$a$$", "$$ 閉じない", "b。"])])
print(md_doc.body_start(lines), md_doc.body_start(["# t"]))
EOF
)
match "md_doc: 見出しの題" "$(nth 1 "$out")" "入れ方 | 題"
match "md_doc: 絵文字の異体字の印を外す" "$(nth 2 "$out")" "True"
match "md_doc: リンクとコメントを外す" "$(nth 3 "$out")" "名前 と  終わり"
match "md_doc: 行の種類" "$(nth 4 "$out")" "\['blank', 'heading', 'table', 'list', 'list', 'quote', 'body'\]"
match "md_doc: 行の番号と種類（見出し・本文・コード・箇条書き）" "$(nth 5 "$out")" "\[(4, 'heading'), (5, 'blank'), (6, 'body'), (7, 'code'), (9, 'code'), (10, 'list')\]"
match "md_doc: 数式のブロックを数式と数える" "$(nth 6 "$out")" "\['math', 'math', 'math', 'math', 'body', 'code', 'code'\]"
match "md_doc: 閉じない数式は本文に戻す" "$(nth 7 "$out")" "\['math', 'body', 'body'\]"
match "md_doc: 本文の始まりの行" "$(nth 8 "$out")" "3 0"
printf '# t\n\n読み\n\n| a | b |\n| --- | --- |\n| あ | い |\n| あ | う |\n' >"$work/docs-case/rules/blocked.md"
out=$(python3 -I - "$root" "$work/docs-case/rules/blocked.md" 2>"$work/blocked.err" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
import md_doc
md_doc.RULES = ["/nonexistent/docs-core.md"]
hook = load_hook("docs-check")
hook.target_paths = lambda suffix: [sys.argv[2]]
try:
    hook.main()
except SystemExit as error:
    print("終了", error.code)
EOF
)
match "docs-check: 止める時は、rules の表が読めない知らせを stdout に出さない" "$out" "終了 2"
check "docs-check: 止める時は、rules の表が読めない知らせを stderr に出す" grep -qF "docs-check: /nonexistent/docs-core.md を読めない" "$work/blocked.err"

finish
