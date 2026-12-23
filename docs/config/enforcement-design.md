# 設計の検査が見ること

> [!NOTE]
> `code-design-check` が何を見て、どこまで見るかと、基準線の扱いが分かる。
> 守り方は [enforcement-models.md](enforcement-models.md) にある。
> 画面の守り方は [enforcement-screens.md](enforcement-screens.md) にある。

## 🧪 検査が見ること

決まりは [code-design.md](../../dotclaude/rules/code-design.md) にある。入口は `dotclaude/hooks/code-design-check.py` である。

| 決まり | 見ること | 上限 |
| --- | --- | --- |
| ファイルの大きさ | 1 つのファイルの行の数。テストも見る | 400 行 |
| ファイルと型 | Swift のファイルの名前と、中の型・拡張する型の名前 | |
| ファイルと型 | private でない型の名前が、ファイルの名前で始まるか。Kotlin はファイルの名前の語で見る | |
| ファイルと型 | Swift の拡張のファイルの `+` の後ろの語が、足す物の名前に入っているか。名前の文書の表の語は通す | |
| ファイルと型 | Swift の画面のモジュールで、語尾の `Model` と画面の部品の語尾が、役割に合う型に付いているか | |
| フォルダ | Swift の 1 つのフォルダで、頭が同じファイルの数。通し番号のファイルは除く | 20 本 |
| 一緒に動く値 | Swift の `@Observable` のクラスの、保存プロパティの `var` の数 | 12 個 |
| 一緒に動く値 | Kotlin の 1 つのファイルの、`mutableStateOf` の `var` の数 | 12 個 |
| 両立しない状態 | Swift の `@Observable` のクラスの、Bool の保存プロパティの数 | 3 個 |
| 派生する値 | Swift の `@Observable` のクラスの、`didSet` と `willSet` の数 | 2 個 |
| モデルの形 | `state`・`input`・`output` の `let` を持つクラスの、直下の保存プロパティの `var` の数 | 0 個 |
| モデルの形 | まとまりを `var` で持っていないか。Swift は、まとまりの型の `var` が 2 つ以上あるクラスを見る | |
| モデルの形 | `@Observable` のクラスが、DB か時計の型の値を直接持っていないか。Kotlin は、状態を持つクラスのファイルを見る | |
| モデルの形 | まとまりのモデルと、入れ子の `State`・`Input` の、`didSet` と `willSet` の数 | 0 個 |
| モデルの形 | 入れ子の `State` の `var` と Bool の数。`Input` は数えない | 12 個・3 個 |
| モデルの形 | `Output` のクラスと拡張の中に、`await`・`async`・`AppDatabase`・`dependencies` が無いか | |
| モデルの形 | `Output` のクラスと拡張の中に、`Date()`・`Date.now` が無いか。Kotlin は `Instant.now()` などを見る | |
| モデルの形 | `dependencies.` を使うファイルに、`Date()`・`Date.now` が無いか | |
| モデルの形 | `self` 以外から `.input.` に書いていないか。代入・添字・`append`・`insert`・`remove`・`toggle` と、`input` を包む `Bindable` を見る | |
| モデルの形 | Swift の `Input` で終わる クラスの `public var` に、`(set)` があるか | |
| モデルの形 | Swift の `Dependencies` で終わる構造体に、`public` の値が無いか | |
| モデルの形 | Kotlin のまとまりの `val` を持つクラスの、直下の `mutableStateOf` の数 | 0 個 |
| モデルの形 | Kotlin の入れ子の `State` の、`mutableStateOf` の `var` と Boolean の数 | 12 個・3 個 |
| モデルの形 | Kotlin の `Output` とその拡張に、`suspend`・DB・`dependencies` が無いか | |
| モデルの形 | Kotlin の `dependencies.` を使うファイルに、`Instant.now()` などが無いか | |
| モデルの形 | Kotlin の `this` 以外から `.input.` に書いていないか。代入と、`add`・`remove`・`put`・`clear` の呼び出しを見る | |
| モデルの形 | Kotlin の `Input` の `var` が、`internal set` か `private set` か。引数の `var` は `internal var` か | |
| モデルの形 | Kotlin の `Input` に、書き換えられる集まりが無いか | |
| モデルの形 | Kotlin のモデルのクラスの `dependencies` が `private` か。まとまりか状態を持つクラスだけを見る | |
| モデルの形 | Swift の `self` 以外の `.dependencies` の読み出しが無いか | |
| モデルの形 | `.output.state`・`.output.input` の読み出しが無いか | |
| 画面の形 | Swift の `@State` の型が、`Model`・`Flow`・`Drag` で終わる型か `Layout` か。Optional と配列は中の型で見て、`@Previewable` の行は除く | |
| 画面の形 | Swift の `struct Layout` の保存プロパティが、寸法の型か動きの段階の型か。段階の型は、同じファイルの `Phase` で終わる `enum` である | |
| 画面の形 | Kotlin の `@Composable` のあるファイルの関数が、`mutableStateOf` の仲間を作っていないか。`@Preview` の関数は除く | |
| 画面の形 | Kotlin の `class Layout` の本体のプロパティが、寸法の型か。型を読み取れない値も止め、コンストラクターの引数は見ない | |
| 画面の形 | Swift の画面のファイルに、`Task {`・`Task(`・`Task.detached` が無いか | |
| 画面の形 | Swift の画面のモジュールの、View でない型と型の外の関数に、`Task` の始まりが無いか | |
| 画面の形 | Kotlin の画面のファイルで、スコープを作っていないか。`rememberCoroutineScope` などを見る | |
| 画面の形 | Kotlin の画面の関数が、スコープから `.launch {`・`.async {` で始めていないか | |
| 今の時刻と今日 | `Date()`・`Instant.now()` などを、引数やプロパティの既定値に書いていないか | |
| 今の時刻と今日 | 時刻を返す関数の既定値に、`Date.init`・`{ .now }`・`Instant::now` などを書いていないか | |
| 画面の部品 | 入れ子の `State` の Bool に、`isShowing〜`・`isConfirming〜` などが無いか | |
| 画面の部品 | 入れ子の `Input` の Bool に、`isLoaded`・`is〜ListFailed` などが無いか | |
| 画面の部品 | 入れ子の `State` の Bool に、`isSaving`・`isWorking`・`working` などが無いか | |
| 画面の部品 | Swift の入れ子の `State` の `public var` が、`fields` と `presented` だけか。`(set)` を閉じた物は除く | |
| 画面の部品 | Kotlin の入れ子の `State` の `var` が、`private` か `private set` か。引数の `var` も見る | |
| 画面の部品 | 入れ子の `State` で、枠の名前を持つ値が枠の型か。`fields` は `Fields` のように見る | |
| 画面の部品 | `ScreenEditable` の `Fields` の値を、同じモジュールの画面でないファイルが `fields.<名前>` で読むか | |
| 画面の部品 | 入れ子の `State` の直下に、`Bool`・数・文字列・日付・ID の型が無いか。その Optional・配列・Set も見る | |
| 画面の部品 | 入れ子の `State` の直下に、部品の型が無いか。`ErrorNotice`・`UndoNotice`・`Shown`・中に持つモデルを見る | |
| 2 つ目を書く | 名前だけが違う同じ形の行が、別のファイルと続けて重なる数。テストと通し番号のファイルは除く | 19 行 |
| 括った後 | Swift の `Shared` のプロトコルが、共通の部品の一覧にあるか。一覧がある時だけ見る | |

## 📏 検査の範囲

ここに無い決まりは、仕組みでは見ていない。画面の形・画面の部品・同じ形の範囲は、[enforcement-screens.md](enforcement-screens.md#-画面の検査の範囲) にある。

- テストのファイルは、大きさだけを見る。
- リポジトリの `.claude/` の下は、道具のためのコードなので見ない。
- `input` への書き込みと `dependencies` の読み出しは、それを持つモデルと同じモジュールだけを見る。
- 別のモジュールの画面からは、コンパイルが止める。モジュールを見分けられないファイルは見る。
- 時刻を返す関数は、戻り値が `Date`・`Instant`・`LocalDate` などの型の関数である。
- その既定値は、今の時刻を作る閉じ込めと関数の参照を見る。名前を付けた関数と時計の既定値は見ない。
- Swift のモジュールは、`Sources/<ターゲット>` のフォルダで見分ける。
- Kotlin のモジュールは、`build.gradle.kts` か `build.gradle` のあるフォルダで見分ける。

## 📝 基準線

今ある外れは、基準線に書いて見送れる。基準線は、アプリの `.claude/code-design-baseline.txt` である。

| 場面 | 検査がすること |
| --- | --- |
| 外れが基準線にある | 通す |
| 外れが基準線に無い、または数が増えた | NG にする |
| 基準線の外れが直った | `make verify` で NG にする。その行を消す |
| 基準線を作り直す | `code-design-check.py --write-baseline` に直したファイルを渡す。渡したファイルの行だけを書き直し、無いファイルの行は消す |
