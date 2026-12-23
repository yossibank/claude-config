---
name: app-init
description: 新しい iOS アプリのリポジトリを、共通の形のひな形から作る。app-plan で企画を書いた後や、人が新しいアプリを始める時に使う。
argument-hint: "<アプリの名前（英小文字で始まる英小文字と数字）> <ストアの表示名>"
allowed-tools: Bash(${CLAUDE_SKILL_DIR}/scripts/create-app.sh *)
---

# アプリを立ち上げる

ビルドとテストが通る新しいアプリのリポジトリを、ひな形から作る手順。

## 入力

| 入力 | 中身 |
| --- | --- |
| 名前 | 英小文字で始まる英小文字と数字。リポジトリとパッケージの名前になる |
| 表示名 | ストアに出す名前 |

## 手順

立ち上げは、次の順に進める。

1. 名前と表示名を人に確かめる。`app-plan` の下書きがあれば、その名前を使う。
2. `create-app.sh` を走らせる。
3. 作ったリポジトリで `make setup` と `make verify` を通す。
4. GitHub にリポジトリを作るかを人に聞く。

```sh
${CLAUDE_SKILL_DIR}/scripts/create-app.sh <名前> <表示名>
```

## create-app.sh がすること

`create-app.sh` は、`~/Applications/AppStore/<名前>/` に次のことをする。置き場所は `CC_APPS_DIR` で変えられる。

- フォルダに `docs/` のほかの中身があれば、`NG` を出して止まる。
- 名前がパッケージのモジュール（`core`・`store` など）と同じ時は、`NG` を出して止まる。
- 表示名に `"`・`\`・改行がある時も、`NG` を出して止まる。
- ひな形を写し、ファイルの中身と名前の `__App__`・`__app__`・`__DisplayName__` を置き換える。
- `docs/` の文書は、無い物だけをひな形から置く。`app-plan` の下書きは上書きしない。
- overview の最初の 1 文を、README の `__Summary__` に写す。
- 土台の型を、`code-screen` の `create-screen.py` の形 `base` で置く。写しは、ひな形に持たない。
- `git init` し、最初の commit を作る。
- 途中で失敗したら、新しく作ったフォルダは丸ごと消す。既にあったフォルダは、`docs/` のほかを消し、この実行で置いた `docs/` の文書も消す。

置き換えた後の名前は、次の形になる。

| 印 | 値 | `kakeibot` の例 |
| --- | --- | --- |
| `__App__` | 名前の頭を大文字にしたもの | `Kakeibot` |
| `__app__` | 引数の名前 | `kakeibot` |
| `__DisplayName__` | 引数の表示名 | 引数のとおり |
| `__Summary__` | overview の最初の 1 文。無ければ、未記入を示す文 | 文のとおり |
| Bundle ID | `com.yossibank.<名前>` | `com.yossibank.kakeibot` |
| App Group | `group.com.yossibank.<名前>` | `group.com.yossibank.kakeibot` |

## ひな形の中身

ひな形は `${CLAUDE_SKILL_DIR}/templates/ios-app/` にある。`templates/` の子フォルダは、アプリ 1 本分のひな形の単位である（今は `ios-app`）。

構成は、claude-config の共通の形に従う。形は、`docs/app/` の ios-architecture と ios-screens にある。

ひな形は、kakeibot からアプリだけの事実を外した形である。ウィジェットと通知のターゲットは入れていない。要る時に、共通の形に合わせて Xcode で足す。

画面のモデルは、`FeatureModels` に置く。`Features` と `AppFeature` は、`Store` に依存しない。最初の画面は、`code-design.md` の「モデルの形」と「画面の形」で書いてある。

| 置き場所 | 中身 |
| --- | --- |
| 直下 | CLAUDE.md、README、Makefile、Brewfile、Mintfile |
| 直下の設定 | `.swiftformat`、`.pre-commit-config.yaml` |
| `docs/` | overview と roadmap。`app-plan` も、ここを写して下書きを書く |
| `docs/architecture-parts.md` | 共通の部品を並べる一覧の、最初の版。土台の型の名前があり、`code-screen` がここを読む |
| `scripts/verify.sh` | 確認の名前とコマンドを受け、成否と失敗の行だけを出す。ログは `.build/verify/` に書く |
| `scripts/find-simulator.sh` | 使える先頭の iPhone のシミュレーターの UDID を出す |
| `ios/` | Xcode プロジェクト・ワークスペース・テストプラン・アプリのターゲット・空のプライバシーの申告 |
| `ios/Packages/<App>Kit` | Core/Shared（`Identifier`）、Store（`AppDatabase` と最初のマイグレーション） |
| 画面（`ios/Packages/<App>App`） | AppFeature（`AppModel`・`RootView`）、DesignSystem、Features（`HomeView`） |
| モデル（`ios/Packages/<App>App`） | FeatureModels（`HomeModel` と、`ScreenParts` を作る関数）。土台の型は、展開の時に置く |

## 報告

人には、次のものを返す。

- 作ったリポジトリのパス
- `make verify` の結果
- GitHub に作ったか（作った時は URL）
- 公開の前に要ること（空の `AppIcon` に入れるアプリアイコンなど）

## 制約

GitHub にリポジトリを作る時は、人の承認を得てから `gh repo create` する。
