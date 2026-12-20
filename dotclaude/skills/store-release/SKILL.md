---
name: store-release
description: App Store に出す前の申告・掲載情報・スクリーンショット・版を確かめ、アーカイブを TestFlight に送る。カスタムプロダクトページも作る。人がストアへの公開や配布、ページ作りを頼んだ時に使う。
argument-hint: "[<アプリのリポジトリ>]"
allowed-tools: Bash(python3 -I ${CLAUDE_SKILL_DIR}/scripts/*), Bash(${CLAUDE_SKILL_DIR}/scripts/take-screenshot.sh *)
---

# ストアに出す

App Store に出す前に要るものをそろえて確かめ、アーカイブを App Store Connect に送る手順。審査への提出は、人が App Store Connect で行う。

## 入力

公開に使うファイルは、アプリのリポジトリの次の場所に置く。無ければ、表のひな形から写して作る。`templates/` の子フォルダは、言語の単位である（今は `ja`）。

| ファイル | ひな形 | 中身 |
| --- | --- | --- |
| `ios/<App>/PrivacyInfo.xcprivacy` | `${CLAUDE_SKILL_DIR}/../app-init/templates/ios-app/ios/__App__/PrivacyInfo.xcprivacy` | 理由の申告が要る API と、集めるデータ |
| `store/ja/*.txt` | `${CLAUDE_SKILL_DIR}/templates/ja/` | 名前・サブタイトル・キーワード・説明・宣伝文・更新の説明と、サポートとプライバシーポリシーの URL |
| `store/screenshots/` | | 6.9 インチの PNG |
| `store/custom-pages.json` | | カスタムプロダクトページの案。作る時だけ置く |
| `store/app-id.txt` | | App Store の ID の数字だけ。最初の公開の後に作る |

## 手順

公開の準備は、次の順に進める。1 つでも `NG` が出たら、直してから次へ進む。各段のやり方は、段ごとのスクリプトの節に、6 と 7 の段は「報告」にある。

1. プライバシーの申告を確かめる。
2. 掲載情報を書いて確かめる。
3. スクリーンショットを撮る。
4. 版の番号を決める。
5. 人の承認を得てから、アーカイブを作って送る。
6. 人に、App Store Connect でする作業を渡す。
7. 最初の公開の後に、人に App Store の ID を聞き、`store/app-id.txt` に数字だけで書く。`create-custom-pages.py` が読む。

## check-privacy.py がすること

`check-privacy.py` は、Swift のコードから理由の申告が要る API を探し、申告と突き合わせる。

- 突き合わせる先は、そのファイルに一番近い上の階層の `PrivacyInfo.xcprivacy` である
- 近くに無ければ、アプリの申告と突き合わせる
- テストのコードと、`Pods`・`build` の下は見ない
- コメントと文字列の中の語は見ない

```sh
python3 -I ${CLAUDE_SKILL_DIR}/scripts/check-privacy.py <アプリのリポジトリ>
```

`NG` の API は、理由のコードを選んで申告する。コードは、Apple の「Describing use of required reason API」にある。

理由が選べない時は、人に聞く。ライブラリは、それぞれが持つ申告を使う。

## check-listing.py がすること

`store/ja/` の文を書き、`check-listing.py` で字数と抜けを確かめる。

```sh
python3 -I ${CLAUDE_SKILL_DIR}/scripts/check-listing.py <アプリのリポジトリ>/store/ja
```

字数の上限は、次のとおりである。

| 項目 | 上限 |
| --- | --- |
| 名前 | 30 字 |
| サブタイトル | 30 字 |
| キーワード | 100 字 |
| 宣伝文 | 170 字 |
| 説明 | 4000 字 |
| 更新の説明 | 4000 字 |
| サポートの URL（`support_url.txt`） | 255 字。`https://` で始める |
| プライバシーポリシーの URL（`privacy_url.txt`） | 255 字。`https://` で始める |

説明の文は、overview の「解決したい不満」と「最初のリリースの機能」から書く。キーワードはカンマで区切る。名前とサブタイトルにある語は、キーワードに入れない。

## take-screenshot.sh がすること

6.9 インチのシミュレーター（iPhone 18 Pro Max など）でアプリを開き、見せたい画面ごとに撮る。`take-screenshot.sh` は、状態バーを 9:41・電池 100% に固定して撮り、大きさを確かめる。撮った後は固定を戻す。

```sh
${CLAUDE_SKILL_DIR}/scripts/take-screenshot.sh <UDID> <アプリのリポジトリ>/store/screenshots/<番号>-<画面>.png
```

撮る画面は 3〜5 枚にし、overview の「解決したい不満」の上位に応える画面から並べる。見せたい状態のデータは、テストデータを入れて作る。

## 版の番号

`MARKETING_VERSION` を人に確かめる。ビルドの番号は、送る時に Xcode が上げる。

## archive-app.sh がすること

`archive-app.sh` は、Release でアーカイブを作り、App Store Connect に送る。

```sh
${CLAUDE_SKILL_DIR}/scripts/archive-app.sh <ワークスペース> <スキーム> <出力先のフォルダ>
```

行き先は、環境変数の `CC_STORE_DESTINATION` で決める。

| 値 | すること |
| --- | --- |
| `upload`（既定） | App Store Connect に送る |
| `export` | 送らずに、出力先に IPA を書き出す |
| `archive` | アーカイブだけを作り、送らない |

ログは、出力先の `archive.log` にある。失敗した時は、`error:` の行だけを出す。

## create-custom-pages.py がすること

`create-custom-pages.py` は、案のファイルのページを App Store Connect に作る。配信中の版がある時だけ使う。`--dry-run` を付けると、送らずに中身と画像の並びを出す。

```sh
python3 -I ${CLAUDE_SKILL_DIR}/scripts/create-custom-pages.py <アプリのリポジトリ> [--dry-run]
```

案のファイルは、次の形で書く。

```json
{
  "locale": "ja",
  "screenshots": {"APP_IPHONE_67": "screenshots"},
  "pages": [
    {"name": "家族", "keywords": ["家族"], "lead": ["09-share.png"], "promotionalText": "…"}
  ]
}
```

| 項目 | 決まり |
| --- | --- |
| `screenshots` | 画像の型と、`store/` から見たフォルダの組。型は配信中のページにそろえる |
| `keywords` | 配信中の版のキーワードにある語だけを選ぶ。ほかのページと同じ語は使わない |
| `lead` | 先頭に並べる画像。残りの画像は、名前の順で後ろに続く |
| `promotionalText` | 170 字まで |

同じ名前のページが既にあれば、作らずに次へ進む。手元のキーワードや画像の枚数と違う時は、stderr で知らせる。キーワードか画像の組が 1 つも無いページは、途中で止まったものとして `NG` で止まる。

審査への提出は、人が App Store Connect で行う。

## 報告

人には、通した確認の結果と、App Store Connect で人がすることを返す。人がすることは、次の順に渡す。終えたら、人に結果を聞く。

1. App のプライバシー（集めるデータの申告）に答える。
2. 年齢の区分・価格・配信する国を決める。
3. 掲載情報とスクリーンショットを入れる。
4. CloudKit Console で、スキーマを Production に Deploy する。
5. TestFlight で、送ったビルドを実機で確かめる。
6. 審査に出す。

4 の段は、CloudKit を使うアプリの時だけ渡す。`.entitlements` の `icloud-services` に `CloudKit` があれば使っている。

> [!WARNING]
> 書き出しと送信には、配布用の署名と App Store Connect のアカウントが要る。手元では確かめていない。

## 制約

`archive-app.sh` は外に出す操作なので、走らせる前に人の承認を得る。`--dry-run` を付けない `create-custom-pages.py` も同じである。API のキーに要る役割は、[store-report](../store-report/SKILL.md) の「API のキー」にある。
