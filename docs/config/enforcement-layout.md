# 並びの検査が見ること

> [!NOTE]
> 並びの検査の、見る範囲と `--fix` が直す物が分かる。
> 決まりは [swift-layout.md](../../dotclaude/rules/swift-layout.md) にある。
> Kotlin は [kotlin-layout.md](../../dotclaude/rules/kotlin-layout.md) にある。

## 📏 検査の範囲

どちらの検査も、テストのファイルと、リポジトリの `.claude/` の下は見ない。

### Swift

Swift の検査は、次の範囲を見る。

- 検査は、SwiftSyntax で構文木を読む。中身は `lib/hooks/swift_layout_check/package/` にある。
- 文の空行は、画面を組み立てるブロックの中を見ない。型が `some` で始まる宣言・`Builder` で終わる属性の宣言・`#Preview` の中である。
- 画面を組み立てるブロックの空行は、`swift-ui.md` の決まりを swift-style-check が見る。
- 1 行に収まるクロージャと `case` は、文の空行を見ない。
- 関数の長さは、型と extension の中の宣言を見る。

### Kotlin

Kotlin の検査は、次の範囲を見る。

- 検査は、ktlint の jar に入っている Kotlin の構文木を、Java の小さなコマンドから読む。中身は `lib/hooks/kotlin_layout_check/` にある。
- 組むには `ktlint` と JDK が要る。`--release 17` で組み、Java 17 以上で動く。
- 文の空行は、画面を組み立てるラムダ（大文字で始まる呼び出しに渡すもの）の中と `@Preview` を見ない。
- 組み立てのラムダの中でも、効果と `on` で始まる引数のラムダは、文の空行を見る。
- 組み立てのラムダの空行は、kotlin-style-check が `kotlin-compose.md` の決まりで見る。
- 値を返すラムダは、呼び出しの名前で見分ける。見分けられないラムダは、最後の式の前の空行を見ない。
- 1 行に収まるラムダは、文の空行を見ない。
- 持つ val と派生の val の見分けがつかない値は、Composable の本体の順で見ない。モデルの中身を読む値と、`animate...AsState` の値である。

## 📝 基準線

今ある外れは、基準線に書いて見送れる。基準線のファイルは、アプリの次の場所に置く。

- Swift は `.claude/swift-layout-baseline.txt`
- Kotlin は `.claude/kotlin-layout-baseline.txt`
- どちらも、リポジトリの根から見たパス

| 場面 | 検査がすること |
| --- | --- |
| 外れが基準線にある | 通す |
| 外れが基準線に無い、または数が増えた | NG にする |
| 基準線の外れが直った | `make verify` で NG にする。その行を消す |
| 基準線を作り直す | 検査の `.py` の `--write-baseline` に、直したファイルを渡す |
| 検査のコマンドを組んでいない | `make verify` は組んでから見る。フックは、知らせて飛ばす |

## 🔧 --fix がすること

`--fix` は、動きを変えない並べ替えだけを行う。渡し方は、言語で次のように違う。

| 言語 | 渡し方 |
| --- | --- |
| Swift | `swift-layout-check.py --fix` にファイルを渡す。アプリの `make format` が呼ぶ |
| Kotlin | `kotlin-layout-check.py --fix` にファイルを渡す。直した後に `ktlint --format` を通す |

直す物と直さない物は、次のとおりである。

| 言語 | 決まり | `--fix` がすること |
| --- | --- | --- |
| Swift | L1・L2 | extension を分け、まとめ、区画の順に並べ替える |
| Swift | L3 | 本体の値・関数・型を extension に出す。入れ子の型から出す時は、親の型の名前を補う |
| Swift | L6・L7 | 空行を足し、消す。1 行の宣言を前に動かすことはしない |
| Swift | L4・L5・L8 | 直さない。手で直す |
| Kotlin | K1・K2・K3 | 宣言を、付いたコメントと注釈ごと区画の順に並べ替える。値を作る順が変わる時と、間にコメントがある時は動かさない |
| Kotlin | K6・K7 | 空行を足し、消す。1 行の宣言を前に動かすことはしない |
| Kotlin | K3 の画面のモデル | 値を作る順が変わるので、直さない |
| Kotlin | K4・K8・K9 | 直さない。手で直す |
