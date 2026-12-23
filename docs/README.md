# docs

人と Claude が読む文書を置く。文書ごとの読む時と中身は、[README.md](../README.md#-文書) の表にある。

## 📂 フォルダ

文書は、読む時でフォルダを分ける。フォルダの役割は、[README の「フォルダ」](../README.md#フォルダ)にある。

| フォルダ | 読む時 |
| --- | --- |
| [app/](app/) | アプリを作る時 |
| [config/](config/) | claude-config を直す時 |
| [images/](images/) | |
| [usage/](usage/) | claude-config を使う時 |

## 🗓️ 読む順

`usage/` と `config/` の文書は、場面ごとに次の順に読む。

| 場面 | 読む順 |
| --- | --- |
| 入れる時 | [setup.md](usage/setup.md) |
| 部品を知る時 | [components.md](usage/components.md) → [hooks.md](usage/hooks.md) → [skills.md](usage/skills.md) |
| アプリの数字を読む時 | [store-report.md](usage/store-report.md) |
| 直す時 | [development.md](config/development.md) → [layout.md](config/layout.md) → [testing.md](config/testing.md) |
| 調べ直す時 | [improvements.md](config/improvements.md) → [enforcement-models.md](config/enforcement-models.md) → [enforcement-screens.md](config/enforcement-screens.md) |
| 検査を変える時 | [enforcement-design.md](config/enforcement-design.md) → [enforcement-layout.md](config/enforcement-layout.md) → [enforcement-docs.md](config/enforcement-docs.md) |
