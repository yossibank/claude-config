---
name: store-report
description: 公開している全アプリの、月ごとのダウンロード・収益・評価・レビューと、掲載から DL までの数字を、グラフ付きのページにし、次の施策を出す。月の初めに前の月の数字を見る時や、人がアプリの数字を聞いた時に使う。
argument-hint: "<YYYY-MM>"
allowed-tools: Bash(python3 -I ${CLAUDE_SKILL_DIR}/scripts/*), Bash(python3 -I ${CLAUDE_SKILL_DIR}/../app-plan/scripts/*)
---

# アプリの数字をまとめる

公開している全アプリの数字を、月ごとのページにまとめ、次の施策を出す手順。

## 入力

引数は、まとめる月の `<YYYY-MM>` である。月の初めに前の月の分を作り、月の途中なら前の日までの分を速報にする。

アプリの置き場所は `CC_APPS_DIR`、ページの置き場所は `CC_STORE_REPORTS_DIR` で変えられる。

| 読むもの・書くもの | 場所 |
| --- | --- |
| 集めるアプリ | `~/Applications/AppStore/*/store/app-id.txt` を持つもの。中身は App Store の ID（数字）だけ |
| 見返すページ | `~/Applications/AppReport/<YYYY-MM>.html`。ブラウザで開く。ページの置き場所の直下には、これだけを置く |
| 表 | `~/Applications/AppReport/.data/<YYYY-MM>.md`。次の施策を書き足す |
| ページのデータ | `~/Applications/AppReport/.data/<YYYY-MM>.json` |

## 手順

1. `write-report.py` で、表と見返すページを作る。前の月のページも、次の月へ移れるように作り直す。
2. 星 2 以下のレビューが増えたアプリは、中身を読んで不満を 3 つまでにまとめる。読むには、`app-plan` の `fetch-rival-reviews.py` に自分のアプリの ID を渡す。
3. `store/custom-pages.json` を持つアプリがあれば、「カスタムプロダクトページの比べ方」で比べる。
4. 「掲載から DL まで」の 2 つの割合を前の月と比べ、「次の施策の選び方」から 1〜3 個を選ぶ。表の最後に `## 次の施策` として、「次の施策の書き方」の形で書き足す。
5. `add-measures.py` で、次の施策を見返すページに入れる。
6. 「報告」の中身を返す。

```sh
python3 -I ${CLAUDE_SKILL_DIR}/scripts/write-report.py <YYYY-MM>
python3 -I ${CLAUDE_SKILL_DIR}/scripts/add-measures.py <YYYY-MM>
python3 -I ${CLAUDE_SKILL_DIR}/../app-plan/scripts/fetch-rival-reviews.py <アプリの ID> [星の上限]
```

このスキルは、`app-plan` のスクリプトに依存する。`app-plan` は競合のレビューを取るが、ここでは自分のアプリのレビューを取る。

## 出力の読み方

取れなかった列は `—` で、理由は表の下の WARNING にある。数字の欠けや途中までの足し込みも、WARNING に出る。

表とページに速報と出た月は、後で確定させる。月のレポートが届く翌月の初めに、`write-report.py` で作り直す。

列の出どころ、数え方、ページの中身は、下の文書にある。

```text
~/Applications/AI/claude-config/docs/usage/store-report.md
```

## API のキー

売上のレポートは、App Store Connect API から取る。次の環境変数を、`~/.zshenv` などで渡す。

| 環境変数 | 中身 |
| --- | --- |
| `ASC_ISSUER_ID` | キーの Issuer ID |
| `ASC_KEY_ID` | キーの ID |
| `ASC_KEY_PATH` | `.p8` のファイルのパス |
| `ASC_VENDOR_NUMBER` | 「支払いと財務レポート」にあるベンダー番号 |

キーは、App Store Connect の「ユーザとアクセス」で作る。要る役割は、スキルごとに次のとおりである。

| スキル | 要る役割 |
| --- | --- |
| store-report | 財務 |
| store-reply | カスタマーサポート |
| store-release の `create-custom-pages.py` | App マネージャ |

いくつかのスキルで使う時は、要る役割をすべて付けるか、Admin にする。

## カスタムプロダクトページの比べ方

`store/custom-pages.json` を持つアプリは、次の順で比べる。

1. App Analytics の「獲得」→「カスタムプロダクトページ」を開く。ページごとの表示・ダウンロード・ダウンロードの割合を比べる。
2. 割合の低いページは、`custom-pages.json` の先頭の画像か宣伝文を入れ替える案を出す。

初回 DL が 5 件に届かないページは、数字が出ない。その時は、比べずに見送ったと書く。

## 次の施策の選び方

一番低い段か、前の月から一番下がった段に効くものを選ぶ。

| 段 | 打ち手 |
| --- | --- |
| インプレッションが少ない | キーワードの見直し、App 内イベント、評価の依頼、Search Ads |
| 開いた割合（閲覧 ÷ インプレッション）が低い | 検索結果の画像、アイコン、名前とサブタイトル。関係の薄いキーワードを外す |
| 初回 DL ÷ 閲覧が低い | 最初の 3 枚のスクリーンショット、ヘッダー、宣伝文、カスタムプロダクトページ |
| 検索の外が少ない | 記事・SNS からカスタムプロダクトページの URL へ流す |

前の月に打った施策があれば、その段の割合が上がったかを先に書く。

## 次の施策の書き方

`## 次の施策` の下に、施策を 1 つずつ箇条書きの 1 項目で書く。`add-measures.py` は、項目を次の形で読む。

| 部分 | 書き方 |
| --- | --- |
| 印 | 項目の頭に、`✅` 済み・`🚧` 進行中・`⬜` これから のどれかを付ける。無ければ、これからとして出す |
| 題 | 印の後から全角の `：` の前まで |
| 中身 | `：` の後ろ。ねらう段と、前の月からの変わり方を書く |

```markdown
- ⬜ 検索結果の画像を差し替える：開いた割合 5.8% を上げる
```

## 報告

人には、次のものを返す。

- 表と、前の月から大きく変わった所
- 星 2 以下のレビューから集めた不満
- カスタムプロダクトページを比べた結果
- 掲載から DL までの段と、次の施策
- 見返すページのパス

> [!WARNING]
> - 分析のレポートの月ごとの分（`MONTHLY`）は、まだ届いた中身で確かめていない。累計はこれを足して作る。
> - 売上の年ごとのレポート（`YEARLY`）は、まだ届いた中身で確かめていない。

## 制約

API のキーの `.p8` のファイルは、リポジトリの外に置く。
