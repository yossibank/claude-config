# 画面と置き場所の守り方

> [!NOTE]
> [code-design.md](../../dotclaude/rules/code-design.md) の画面の形から置き場所までの決まりを、今は何で守っているかが分かる。
> 守り方の強さとセルの書き方は、[enforcement-models.md](enforcement-models.md) にある。

## 🗺️ 決まりと守り方

行は、code-design.md の節と表の順に並べる。数の上限は、code-design.md の「守らせる仕組み」にある。検査が見ることと基準線は、[enforcement-design.md](enforcement-design.md) にある。

### 画面の形

画面の持ち物の決まりは、次のように守る。検査の関数は、`view.py` にある。

| 決まり | Swift | Kotlin |
| --- | --- | --- |
| モデル・流れ・指の動きを追う型 | 検査 `check_swift_view`。`@State` の型の名前の終わりだけを見る | レビューのみ。`remember` の中身は見ない |
| 見た目の値 | 検査 `check_swift_view`。寸法の型の `@State` は、`Layout` にまとめるよう知らせる | 検査 `check_kotlin_view`。寸法の型の `mutableStateOf` は、`Layout` にまとめるよう知らせる |
| 意味のある状態 | 検査 `check_swift_view`。`@State` の行だけを見る | 検査 `check_kotlin_view`。`mutableStateOf` の仲間だけを見る |
| `Layout` の中・動きの段階の型 | 検査 `check_swift_layout`。型を読み取れない値も止め、段階の型は名前と同じファイルの宣言を見る | 検査 `check_kotlin_layout`。引数と getter は見ない |
| Swift の寸法の型 | 検査 `check_swift_layout`。`SWIFT_METRICS` と比べる | |
| SwiftUI の寸法の型 | 検査 `check_swift_layout`。`SWIFT_METRICS` と比べる | |
| Kotlin の dp の型 | | 検査 `check_kotlin_layout`。`KOTLIN_METRICS` と比べる |
| Kotlin の px の型 | | 検査 `check_kotlin_layout`。`KOTLIN_METRICS` と比べる |
| 型の包み | 検査 `check_swift_layout`。包みの中の型を見る | 検査 `check_kotlin_layout`。見方は Swift と同じである |
| Kotlin の状態 | | 検査 `check_kotlin_view`。`@Composable` のあるファイルの関数を見る |

次の決まりは、許す決まりなので、守るものが無い。

- 仕組みの持ち物
- 外から受け取る物
- DesignSystem の部品
- プレビュー

DesignSystem のフォルダは、`is_part_library` が検査から外す。`@Previewable` の行と `@Preview` の関数も外す。

新しい画面は、`code-screen` のひな形から始める。ひな形が検査を通ることは、`tests/skills/code-screen.sh` が確かめる。Swift のひな形は、仮のパッケージでビルドとテストも通す。

非同期の処理の決まりは、次のように守る。検査の関数は、`effect.py` にある。

| 決まり | Swift | Kotlin |
| --- | --- | --- |
| 入口 | 検査 `check_swift_effect`。画面のファイルと画面のモジュールの `Task` の始まりを見て、モデルと同じモジュールの View でない型は見ない | 検査 `check_kotlin_effect`。スコープを作る行と、関数の中の `.launch {`・`.async {` を見る |
| 出口 | レビューのみ | レビューのみ |
| 画面の寿命の読み込み | レビューのみ。`.task` の中身は見ない | レビューのみ。`LaunchedEffect` の中身は見ない |
| 画面だけの非同期 | 検査 `check_swift_effect`。`Task<…>?` の保存プロパティへの代入と `cancel()` の有無を見る | 検査 `check_kotlin_effect`。許す形は無く、`LaunchedEffect` か `pointerInput` の中に書く |

DesignSystem の部品の非同期は、許す決まりなので、守るものが無い。

### 画面の部品

実行中の印と、表示中のもの・読んだ印の Bool は、`flags.py` の検査が名前で止める。`State` の枠は、`slots.py` の検査が名前で止める。

| 決まり | Swift | Kotlin |
| --- | --- | --- |
| 枠の名前と型 | 検査 `check_swift_slots`。書かれた型か初めの値の呼び出しの、頭の名前だけを見る | 検査 `check_kotlin_slots`。`mutableStateOf` の中の値も読み、見方は Swift と同じである |
| 書く範囲 | 検査 `check_swift_slots`。`(set)` を閉じない `public var` を見る | 検査 `check_kotlin_slots`。`private` でも `private set` でもない `var` を見る |
| `fields` の中身 | 検査 `check_unread_fields`。同じモジュールの画面でないファイルの `fields.<名前>` を探す | 検査 `check_unread_fields`。`@Composable` の無いファイルと、`Fields` の本体・拡張・`with(fields)` の中の語を探す |
| `Fields`・`Presented` の印 | レビューのみ。`ScreenEditable` への適合は見ない | レビューのみ |
| 直下の裸の値 | 検査 `check_swift_bare`。書かれた型か初めの値で読み、`@ObservationIgnored` の `private` は見ない | 検査 `check_kotlin_bare`。`mutableStateOf` の `var` だけを見る |
| 裸の ID の型 | 検査 `check_swift_bare`。名前が `ID` で終わる型と `Identifier<…>` を、裸の値と同じに見る | 検査 `check_kotlin_bare`。見方は Swift と同じである |
| 部品の型の置き場 | 検査 `check_swift_parts`。直下の保存プロパティの型を、書かれた型か初めの値の呼び出しで読む | 検査 `check_kotlin_part_types`。直下と引数の `val`・`var` を見て、`get()` の読み口は見ない |
| 枠に入らない値の行き先 | レビューのみ。裸の値を送った先が合うかは見ない | レビューのみ |

次の部品は、レビューのみで守る。

- `EditFlow`・`EditFlowSource`
- `editSheet`・`EditSheet`
- `UndoNotice`・`ScreenWait`
- `ObservationRound`
- `TabScreen`

### 重複

同じ形の検査は、Swift と Kotlin を別々に比べる。

| 決まり | Swift | Kotlin |
| --- | --- | --- |
| 書く前 | 文だけ。探したかどうかは、差分に出ない | 文だけ。探したかどうかは、差分に出ない |
| 2 つ目を書く | 検査 `Clones.check`。名前を伏せて、20 行以上の重なりだけを見る | 検査 `Clones.check`。見る範囲は Swift と同じである |
| 一覧を回す | レビューのみ | レビューのみ |
| 定型の並び | レビューのみ。20 行以上の写しは、`Clones.check` が当てる | レビューのみ。20 行以上の写しは、`Clones.check` が当てる |
| 括った後 | 検査 `check_parts`。共通の部品の一覧がある時だけ見る | レビューのみ |
| 別の OS へ写す | レビューのみ | レビューのみ |

### API の形

次の決まりは、Swift も Kotlin もレビューのみで守る。

- 引数
- 戻り値
- 対象が無い時
- エラーの型
- 型付きの値
- 2 つの場合
- 検証

### 置き場所

層の境目の Swift は、ひな形の `Package.swift` の依存の向きで確かめた。

| 決まり | Swift | Kotlin |
| --- | --- | --- |
| 計算 | レビューのみ | レビューのみ |
| 文字列の組み立て | レビューのみ | レビューのみ |
| 数値 | レビューのみ | レビューのみ |
| 層の境目 | 型。下のターゲットは上を import できず、文言を下の層に書くことだけはレビューで見る | 未確認 |
| ファイルの大きさ | 検査 `check_length`。テストのファイルも見る | 検査 `check_length`。テストのファイルも見る |
| ファイルと型 | 検査 `check_swift_name`・`check_swift_types`。語は `names.py` の検査が見る | 検査 `check_kotlin_types`。ファイルと同じ名前の型があるかは見ない |

## 📏 画面の検査の範囲

ここに無い決まりは、仕組みでは見ていない。モデルと全体の範囲は、[enforcement-design.md](enforcement-design.md#-検査の範囲) にある。

### 画面の形の範囲

画面の形の検査は、ファイルと型を次のように見分ける。

- 画面の形は、`DesignSystem`（Kotlin は `designsystem`）のフォルダの下を見ない。
- 画面の形は、`@State` の行と関数の中の行を 1 行ずつ見る。型は、書かれた型か初めの値の頭で読む。
- `@State` の型が同じファイルにあり、寸法の型の値だけを持つ時は、`Layout` にまとめるよう知らせる。
- 画面のファイルは、View か ViewModifier を宣言するファイルである。
- 同じモジュールの View を拡張するファイルと、`extension View` のファイルも画面と見る。
- モデルを持たずに View を宣言するモジュールでは、`@Observable` のクラスとその拡張のファイルも画面と見る。
- そのモジュールの View がモデルを持つ時は、画面のモジュールと見て、残りのファイルも画面と見る。
- View がモデルを持つとは、View のファイルに、型の名前が `Model` で終わる値があることである。
- 画面のモジュールでも、OS が呼ぶ型を宣言するか拡張するファイルは、画面と見ない。
- OS が呼ぶ型は、`NSObject`・`TimelineProvider`・`AppIntent` などを継ぐ型である。
- 名前が `Delegate` で終わる型を継ぐ型と、それらをプロトコル越しに継ぐ型も、同じに見る。
- モデルと View が同じモジュールにある時は、View でない型の `Task` を見ない。
- モジュールを見分けられない時は、同じフォルダの下の View を拡張するファイルまでを画面と見る。
- 画面のファイルでも、`Task<…>?` の保存プロパティに入れて `cancel()` で取り消す `Task` は通す。
- その保存プロパティは、同じファイルの View の外で宣言した物だけを見る。`@State` は当たらない。
- Kotlin の画面のファイルは、`@Composable` のあるファイルである。
- スコープを作る物は、`rememberCoroutineScope`・`CoroutineScope(` を見る。`MainScope(` と `GlobalScope` も見る。
- Kotlin のコルーチンは、`@Preview` の関数を除く。`.launch {` と `.async {` は、クラスの中を見ない。
- `LaunchedEffect` と、その中の受け手の無い `launch {`、波かっこの続かない `launch(` は通す。

### 画面の部品の範囲

画面の部品の検査は、入れ子の型の宣言を次のように読む。

- 画面の部品は、入れ子の `State` と `Input` の、保存プロパティだけを見る。
- 表示の名前は、`show〜Sheet` のような、シートなどの語で終わる物も見る。`isScheduleOpen` は通す。
- `State` の読んだ印は、`isLoaded`・`isLoadFailed`・`is〜ListFailed` だけを見る。`isHomeLoaded` のような合図は通す。
- 実行中の名前は、型が Bool の物だけを見る。どの処理かを持つ `working: Work?` は通す。
- 枠の型は、書かれた型か、初めの値の呼び出しの名前で読む。ジェネリクスは頭の名前で見て、読めない値は見ない。
- 枠の型が `Fields` などの名前かだけを見る。`Fields` と `Presented` が `ScreenEditable` に適合するかは見ない。
- `Fields` の読み出しは、宣言の行に `ScreenEditable` を書いた `Fields` だけを見る。Kotlin は、閉じかっこの行で見る。
- 同じモジュールの画面でないファイルの `fields.<名前>` を、読んだと見る。モジュールを見分けられない時は、同じフォルダを見る。
- Swift は、`Fields` の拡張と計算プロパティで使う語も、読んだと見る。
- Kotlin は、`Fields` の本体・拡張・`with(fields)` の中で使う語も、読んだと見る。
- 裸の値は、書かれた型か、`0`・`false`・`""`・`[String]()` などの初めの値で読む。`let` と `(set)` の別は問わない。
- `@ObservationIgnored` の `private` の値は、仕組みの内側なので見ない。Kotlin は、`mutableStateOf` の `var` だけを見る。
- ID の型は、Optional・配列・Set を外した中の型の名前が `ID` で終わる型と、`Identifier<…>` である。`[Item.ID: Mark]` のような辞書と、ID を中に持つ値の型は見ない。
- 部品の型は、書かれた型か、初めの値の呼び出しの名前で読む。Optional と配列は中の型で見る。
- 部品の型は、`State` の直下の保存プロパティだけを見る。Kotlin は、本体と引数の `val` と `var` を見る。
- `notices`・`presented`・`submodels` などの枠の型の中は見ない。計算プロパティと `get()` の読み口も見ない。
- 枠の名前を持つ値は、枠の型の検査が見るので、部品の型としては数えない。
- 画面から `state` への書き込みは見ない。`fields` と `presented` への書き込みは、画面に許されているためである。

### 同じ形の範囲

同じ形の検査は、次のように行を数える。

- 同じ形は名前を伏せて比べるので、名前を変えただけの写しも当たる。
- 型の保存プロパティ・init の引数の並び・`self.x = x` だけの行は、データの宣言なので数えない。
- 注釈の行は、複数行の引数も含め、データの宣言として数えない。
- interface・protocol・abstract の本体の無い関数の宣言も、同じく数えない。
