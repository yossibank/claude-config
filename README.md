# claude-config

Claude Code の全リポジトリに共通の決まり・フック・スキルを、`~/.claude` に配る。

<img src="docs/images/tech.svg" alt="Claude Code、Python 3.9 以上、Bash、Git">

## ✨ 機能

| 部品 | できること | 一覧 |
| --- | --- | --- |
| 決まり | 文書・コード（Swift・Kotlin）・設計・報告の書き方を、当たるファイルを触る時に読み込ませる | [components.md](docs/usage/components.md#-決まりと返す形) |
| フック | 決まりを読まずに進めた時や、確認の前に出そうとした時に止める。書き方の外れは、直すよう返す | [hooks.md](docs/usage/hooks.md) |
| スキル | 企画・PR・App Store・手入れを、決まった手順で進める | [skills.md](docs/usage/skills.md) |
| エージェント | 探す・作る・確かめる仕事を、重さに合うモデルに任せる | [components.md](docs/usage/components.md#-エージェント) |
| ひな形 | ビルドとテストが通る iOS アプリのリポジトリを作る | [ios-app](dotclaude/skills/app-init/templates/ios-app/) |

## 🗺️ 全体像

```mermaid
flowchart LR
    install["config-install.sh"] -->|dotclaude/ をリンクする| home["~/.claude"]
    install -->|混ぜる| settings["settings.json"]
    home --> rules["CLAUDE.md・rules/"]
    home --> skills["skills/・agents/"]
    home --> styles["output-styles/"]
    settings -->|ツールの前後で呼ぶ| run["hooks/run.sh"]
    run --> hooks["hooks/*.py"]
    skills --> scripts["skills/*/scripts/"]
    hooks --> lib["lib/"]
    scripts --> lib
    bin["bin/"] --> lib
```

### フォルダ

```text
claude-config/
├── CLAUDE.md
├── bin/
├── docs/
│   ├── app/
│   ├── config/
│   ├── images/
│   └── usage/
├── dotclaude/
│   ├── CLAUDE.md
│   ├── README.md
│   ├── agents/
│   ├── hooks/
│   ├── output-styles/
│   ├── rules/
│   ├── settings.json
│   └── skills/
├── lib/
│   ├── bin/
│   └── hooks/
└── tests/
    ├── bin/
    ├── hooks/
    ├── skills/
    └── support/
```

| フォルダ | 役割 | 読み手 |
| --- | --- | --- |
| [bin/](bin/) | 入れる・検査する、文書を読む・作る、ビルドのゴミを消す、PR をマージするスクリプトの入口 | 人・仕組み |
| [docs/app/](docs/app/) | アプリの共通の構成。アプリのリポジトリから名前で指される | 人・Claude |
| [docs/config/](docs/config/) | claude-config を直す時の決まり | 人・Claude |
| [docs/images/](docs/images/) | 文書の画像 | 人 |
| [docs/usage/](docs/usage/) | claude-config の部品と、入れ方 | 人・Claude |
| [dotclaude/](dotclaude/) | `~/.claude` に配るもの。中の形は `~/.claude` と同じにする | 人・Claude・仕組み |
| [dotclaude/CLAUDE.md](dotclaude/CLAUDE.md)・[dotclaude/rules/](dotclaude/rules/) | いつも、または当たるファイルを触る時に読み込まれる決まり | Claude（一部は人） |
| [dotclaude/agents/](dotclaude/agents/) | 任せる相手 | Claude |
| [dotclaude/hooks/](dotclaude/hooks/) | 決まりを守らせるフック | 仕組み |
| [dotclaude/output-styles/](dotclaude/output-styles/) | 報告の形 | Claude |
| [dotclaude/settings.json](dotclaude/settings.json) | フックと許可の登録 | 仕組み |
| [dotclaude/skills/](dotclaude/skills/) | 手順と、手順が走らせるスクリプト | Claude |
| [lib/](lib/) | フック・スクリプト・スキルの入口から読まれる中身 | 仕組み |
| [tests/](tests/) | フックとスクリプトのテスト | 人・仕組み |
| [CLAUDE.md](CLAUDE.md) | このリポジトリだけの決まり | Claude |

## 💻 実行環境

| 道具 | 版 |
| --- | --- |
| Claude Code | 最新 |
| Python | 3.9 以上 |
| Bash | |
| Git | |
| jq | 最新 |
| session-handoff プラグイン | 最新 |
| テストの道具（`rsync`・`swift`・`ktlint`・JDK） | [testing.md](docs/config/testing.md#-テスト) |

## 🚀 入れ方

```sh
git clone https://github.com/yossibank/claude-config ~/Applications/AI/claude-config
~/Applications/AI/claude-config/bin/config-install.sh
```

## 📚 文書

| 文書 | 読む時 | 中身 |
| --- | --- | --- |
| [bin/README.md](bin/README.md) | 入口のスクリプトを探す時 | 名前の頭のまとまりと、一覧のある文書 |
| [docs/README.md](docs/README.md) | 文書を読む順を決める時 | docs のフォルダの役割と、場面ごとの読む順 |
| [dotclaude/README.md](dotclaude/README.md) | 配るものを探す時 | 配るものの種類と、一覧のある文書 |
| [lib/README.md](lib/README.md) | 共通の処理を探す時 | lib の名前の頭と持ち主の子フォルダ、ファイルの一覧 |
| [tests/README.md](tests/README.md) | テストを探す時 | テストと、テストの共通の処理の一覧 |

### アプリを作る時

| 文書 | 読む時 | 中身 |
| --- | --- | --- |
| [docs/app/ios-architecture.md](docs/app/ios-architecture.md) | 構成を決める時 | iOS アプリのフォルダ、依存の向き、テスト |
| [docs/app/ios-naming.md](docs/app/ios-naming.md) | ファイルを足す・名前を付ける時 | iOS アプリのフォルダとファイルの名前、迷いやすい置き場所 |
| [docs/app/ios-screens.md](docs/app/ios-screens.md) | 画面を足す・起動の流れを変える時 | iOS アプリの画面とモデルの分け方、土台の型、起動と外からの入口 |

### claude-config を直す時

| 文書 | 読む時 | 中身 |
| --- | --- | --- |
| [docs/config/development.md](docs/config/development.md) | claude-config を直す時 | 名前の付け方・スクリプトの書き方・共通の処理・足し方 |
| [docs/config/enforcement-design.md](docs/config/enforcement-design.md) | 設計の検査の範囲を変える時 | 設計の検査が見ることと上限、基準線 |
| [docs/config/enforcement-docs.md](docs/config/enforcement-docs.md) | 文書の検査を足す・消す時 | docs-check と config-audit が見ること |
| [docs/config/enforcement-layout.md](docs/config/enforcement-layout.md) | 並びの検査を変える時 | 並びの検査の範囲、基準線、`--fix` が直す物 |
| [docs/config/enforcement-models.md](docs/config/enforcement-models.md) | 状態・モデルの検査を足す・消す時 | 状態とモデルの決まりごとの守り方（型・検査・レビュー） |
| [docs/config/enforcement-screens.md](docs/config/enforcement-screens.md) | 画面・置き場所の検査を足す・消す時 | 画面・重複・API・置き場所の決まりごとの守り方 |
| [docs/config/improvements.md](docs/config/improvements.md) | claude-config を調べ直す時 | まだ直していない改善と、直さないと決めたこと |
| [docs/config/layout.md](docs/config/layout.md) | ファイルを置く・分ける時 | フォルダの分け方、置ける場所、数が増えた時に分ける合図 |
| [docs/config/testing.md](docs/config/testing.md) | claude-config を確かめる時 | make のコマンド・テストの置き方 |

### claude-config を使う時

| 文書 | 読む時 | 中身 |
| --- | --- | --- |
| [docs/usage/components.md](docs/usage/components.md) | 部品を知る時 | 決まり・エージェント・スクリプト・環境変数 |
| [docs/usage/hooks.md](docs/usage/hooks.md) | フックを知る時 | フックが呼ばれる時と動き、無効にする方法 |
| [docs/usage/setup.md](docs/usage/setup.md) | 入れる時 | config-install.sh がすること、settings.json の混ぜ方 |
| [docs/usage/skills.md](docs/usage/skills.md) | スキルを選ぶ時 | スキルを使う順と一覧 |
| [docs/usage/store-report.md](docs/usage/store-report.md) | アプリの数字を読む時 | store-report の数字の出どころと、ページの中身 |

### 文書の決まり

| 文書 | 読む時 | 中身 |
| --- | --- | --- |
| [dotclaude/rules/docs-app.md](dotclaude/rules/docs-app.md) | アプリの文書を書く時 | アプリの文書ごとの役割と、足す条件 |
| [dotclaude/rules/docs-claude.md](dotclaude/rules/docs-claude.md) | Claude が読む文書を書く時 | 飾らない形と、節の並び |
| [dotclaude/rules/docs-core.md](dotclaude/rules/docs-core.md) | 文書を書く時 | 文書の運用・文・表現 |
| [dotclaude/rules/docs-human.md](dotclaude/rules/docs-human.md) | 人が読む文書を書く時 | README と docs の見た目、README の形 |
