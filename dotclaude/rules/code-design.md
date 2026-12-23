---
paths:
  - "**/*.swift"
  - "**/*.kt"
---

# 設計の決まり

Swift と Kotlin のコードを読み書きする時に読み込まれる決まり。不正な状態と写しを作らない形を決め、検査で止める数を示す。

## 状態の持ち方

画面のモデルと状態のクラスは、不正な状態を作れない形で値を持つ。

| 対象 | 決まり |
| --- | --- |
| 一緒に動く値 | 必ず一緒に書き換える値は、1 つの型にまとめる。Swift は `struct`、Kotlin は `data class` にする |
| 両立しない状態 | Bool や Optional を並べず、1 つの値で持つ。Swift は `enum`、Kotlin は `sealed interface` にする |
| 表示中のもの | シート・確認・メニューは、開いている 1 つを表す値で持つ。種類ごとの Bool を並べない |
| 段階のある処理 | 待ち・実行中・済み・失敗は、段階を表す 1 つの値で持つ |
| 読み込んだ値 | 値と「読んだ」のフラグを組にしない。値を Optional にするか、読み込みの段階の型に入れる |
| 入力の下書き | 入力の項目は、1 つの下書きの型にまとめる。変更の有無は、読み込んだ時の値と比べて出す |
| 派生する値 | 保存せず、計算で出す。重い計算は、入力を 1 つの型にまとめ、1 か所で作り直す |
| 値を覚える | 計算の結果を覚える時は、元の入力を鍵にする。入力ごとに手で消さない |
| 今の時刻と今日 | 型の中で作らず、引数で受け取る。引数の既定値には、値も、今の時刻を返す関数も書かない |
| 書き換える範囲 | 外から読むだけの値は、外から書けない範囲にする。Swift は `private(set)`、Kotlin は `private set` にする |

## モデルの形

画面のモデルは、次のまとまりだけを持つ。使わないまとまりは書かない。Swift は `let`、Kotlin は `val` で持つ。

| まとまり | 型 | 持つもの |
| --- | --- | --- |
| `state` | `@Observable` のクラス `State` | 人の操作で変わる値と、表示中のもの。中は「画面の部品」の枠で組む |
| `input` | `@Observable` のクラス `Input` | DB から来る値と、最初に渡されて変わらない値。DB から読んで人が選んで保存する値も、ここに置く |
| `output` | クラス `Output` | `input` と `state` から計算で出す値 |
| `dependencies` | 構造体 `Dependencies` | DB と時計 |

まとまりの中は、次の決まりで書く。

| 対象 | 決まり |
| --- | --- |
| 連動する値 | `didSet` を書かない。`private(set)` にして、`State` の関数で一緒に書き換える |
| 派生する値 | `Output` の計算プロパティで出す。重い計算だけ、読んだ値が変わるまで覚える部品で包む |
| `Output` の中 | DB・`dependencies`・`async` を使わない。操作と読み込みは、モデルの関数に置く |
| 入力の下書き | `State` の値から、`Output` が下書きの型を作る。変更の有無は、`input` に置いた読み込み時の下書きと比べる |
| 今の時刻 | `dependencies` の時計から受け取る。モデルのファイルで `Date()` を書かない |
| View | `model.state.x`・`model.input.x`・`model.output.x` の形で読む。モデルに転送のプロパティを足さない |
| `input` に書く | モデルの関数だけが書く。View やほかの型からは書かず、`Bindable` でも包まない |
| 共通の型 | まとまりの中身が共通の型で足りる時は、入れ子の型を作らずに、それを使ってよい |
| 子のモデル | 子のモデルや画面に渡す物は、モデルの関数が作る。View は `dependencies` を読まない |
| 外に見せる範囲 | Swift の `Input` の `public` な `var` は、`public internal(set)` にする。`Dependencies` の中身は `public` にしない |
| DB と時計 | `@Observable` のクラスは、名前によらず直接持たない。`dependencies` にまとめ、まとまりの形にする |
| 共通のプロトコル | 転送のプロパティを求めない。`state` と `input` を求め、そこから読む |
| `Output` と時刻 | 日付で足りる時は、`state` の今日を使う。時刻が要る時は、モデルの関数が引数で渡す |
| 見せない持ち物 | 進行中の処理や頼み直しの控えは、見張らない値にする。画面から触れない所に置く |

`State` の枠に入らない値は、種類で行き先を決める。

| 値の種類 | 例 | 行き先 |
| --- | --- | --- |
| 外から渡される値 | `today` | `input` |
| ほかの値から計算できる値 | 合計・出してよいか | `output` |
| 表示中のものの一部 | 光らせる項目 | `presented` |
| 時間で消える物 | 消した検索履歴の取り消し | `notices` |
| 一緒に変わる値 | 期間の位置と進む向き | 振る舞いを持つ値の型。`State` の直下に 1 つ置く |
| 1 つだけの途中の値 | 待っている日付 | 意味の名前の値の型（例: `PendingDay`）。enum の値は、先に `presented` などを考える |

`State` の直下には、次の物だけを置く。

| 置ける物 | 決まり |
| --- | --- |
| 枠と部品の型 | 枠と、`ObservationRound` などの部品の型。枠に置く部品の型は、下の「画面の部品」の表のとおり枠の中だけに置く |
| 振る舞いを持つ値の型 | 1 つの概念を 1 つのプロパティで持つ。書く範囲は、Swift は `private(set)` か `internal(set)` にする |
| 裸の値 | 置かない。`Bool`・数・文字列・日付・ID の型と、その Optional・配列・Set は、上の行き先に送る |
| ID の型 | `…ID`・`Identifier<…>` も裸の値と見る。画面で選ぶ物は `fields` に置き、モデルだけが決める物は値の型に包む |

Kotlin は、同じまとまりを次の形で書く。

| まとまり | Kotlin の形 |
| --- | --- |
| `state` | 入れ子の `class State`。値は `private set` の `mutableStateOf` の `var` か、部品の `val` で持つ |
| `input` | 入れ子の `class Input`。値は `internal set` の `mutableStateOf` で持ち、集まりは書き換えられない型にする |
| `output` | 入れ子の `class Output`。`derivedStateOf` はここに置き、計算は拡張に分けてよい |
| `dependencies` | `private val` で持ち、型は `private class Dependencies` にする。モデルの関数だけが使う |

## 画面の形

画面は、意味のある状態を持たない。Swift の `View` と Kotlin の Composable が持てる物は、次のとおりである。

| 持ち物 | Swift | Kotlin |
| --- | --- | --- |
| モデル | `@State` の、型の名前が `Model` で終わる値。子のモデルも同じ | `remember { XModel(...) }` |
| 流れ | `@State` の、型の名前が `Flow` で終わる値。モデルと同じまとまりを持ち、親のモデルの関数が作る | `remember { XFlow(...) }` |
| 指の動きを追う型 | `@State` の、型の名前が `Drag` で終わる値。下の「画面だけの非同期」の型である | `pointerInput` の中に書く。型は作らない |
| 見た目の値 | `@State private var layout = Layout()`。型は、View の入れ子の `struct Layout` にする | `remember { Layout() }`。型は、画面のファイルの `class Layout` にする |
| 仕組みの持ち物 | `@FocusState`・`@Namespace`・`@GestureState` | `rememberScrollState`・`rememberLazyListState`・`FocusRequester` など |
| 外から受け取る物 | `@Environment`・`@Bindable var model`・`let model` | 引数と `CompositionLocal` |

持ち物は、次の決まりで置く。

| 対象 | 決まり |
| --- | --- |
| 意味のある状態 | モデルの `state` に置く。出しているシート・確認中か・編集中か・選んでいる物・入力中の文字である |
| `Layout` の中 | 寸法・位置・スクロールの型と、動きの段階の型だけを置く。Bool・文字列・整数・ID・ドメインの型は置かない |
| 動きの段階の型 | 見た目の動きの途中を表す、同じファイルの `enum`。名前を `Phase` で終え、画面の意味を持たせない |
| Swift の寸法の型 | `CGFloat`・`CGSize`・`CGRect`・`CGPoint`・`CGVector` |
| SwiftUI の寸法の型 | `EdgeInsets`・`ScrollPosition`・`ScrollGeometry`。動きの進みは、`Double` と `Angle` で持つ |
| Kotlin の dp の型 | `Dp`・`DpSize`・`DpOffset`・`PaddingValues` |
| Kotlin の px の型 | `Float`・`Offset`・`Size`・`Rect` と、`Int` の版の `IntOffset`・`IntSize`・`IntRect` |
| 型の包み | 寸法の型の Optional・配列・集合と、値が寸法の型の辞書は置ける。辞書の鍵は問わない |
| Kotlin の状態 | Composable の関数で、`mutableStateOf` の仲間を直接作らない。作るのは、モデルと状態のクラスと `Layout` の中だけにする |
| DesignSystem の部品 | モデルを持てないので、この決まりの外に置く。部品の中だけで閉じる状態は、部品が持ってよい |
| プレビュー | `@Previewable` の `@State` と `@Preview` の関数は、この決まりの外に置く |

新しい画面は、`code-screen` のスキルのひな形から始める。モデル・画面・テストが、この節の形で置かれる。

画面は、非同期の処理を自分で始めない。入口と出口は、次の決まりで書く。

| 対象 | 決まり |
| --- | --- |
| 入口 | 画面は、モデルの口から処理を始める |
| 入口の書き方 | Swift は `Task` を画面に書かない。Kotlin は、画面でスコープを作らず、スコープから `launch` しない |
| 出口 | モデルは、結果を `state` に置く。画面は、関数の戻り値を待たずに、`state` の変化を 1 か所で受ける |
| 画面の寿命の読み込み | Swift の `.task` と Kotlin の `LaunchedEffect` は書いてよい。中では、モデルの関数を呼ぶだけにする |
| 画面だけの非同期 | 指の動きを追うような処理は、View でない型に置く。始めた処理は値で持ち、取り消せるようにする |
| Kotlin の画面だけの非同期 | `LaunchedEffect` と `pointerInput` の中に書く |
| DesignSystem の部品の非同期 | 呼ぶモデルが無いので、この決まりの外に置く |

## 画面の部品

画面のモデルの決まった並びは、アプリの `Shared` の部品で書く。部品は、iOS と Android で同じ名前と意味にする。

`State` は、決まった名前の枠だけで組む。どのモデルも同じ読み方になり、検査は名前で見る。

| 枠 | 型 | 書く人 | 入れる物 |
| --- | --- | --- | --- |
| `fields` | `Fields`。`ScreenEditable` の struct で、Kotlin は data class | 画面 | 入力と選んでいる物。モデルが読む物に限る |
| `presented` | `Presented`。`Shown` を名前付きで並べた `ScreenEditable` の型 | 画面 | シート・確認・パネル・開いている行など、表示中のもの全部 |
| `notices` | `Notices`。`ErrorNotice`・`UndoNotice` を名前付きで並べた型 | モデル | 時間で消える知らせ全部。エラーは `notices.error` に置く |
| `task` | `ModelTask` | モデル | 実行中の印と、二度押しの防ぎ |
| `outcome` | `ScreenOutcome<Outcome>` | モデル | 画面への結果 |
| `submodels` | `Submodels`。`State` が持つ小さいモデルを並べた struct | モデル | 電卓・アイコンの編集などのモデル |

枠は、次の決まりで書く。枠に入らない値の行き先は、「モデルの形」の表にある。

| 対象 | 決まり |
| --- | --- |
| 置く枠 | 要る枠だけを置く。小さいモデルは、`fields` と `notices` だけのように省いてよい |
| 中身が 1 つの枠 | 1 つでも型で包む（例: `presented.sheet`）。どのモデルも同じ読み方にするため |
| 枠の名前 | 表の名前は、表の型の値だけに使う。Optional にもしない |
| 部品の型 | 次の 3 行の型は、`State` の直下に置かず、枠の中に置く。同じ役目の値を 2 通りで書かないため |
| 知らせの部品 | `ErrorNotice` は `notices.error` に置く。`UndoNotice<…>` は `notices` に意味の名前で置く |
| 表示の部品 | `Shown<…>` は、`presented` に意味の名前で置く |
| 中に持つモデル | 名前が `Model` で終わる型と `AmountCalculator` は、`submodels` に意味の名前で置く |
| 共通の読み口 | `NoticeHolding` などが求める値は、`notices.error` を返す計算プロパティで渡してよい |
| Swift の書く範囲 | 画面が書く `fields`・`presented` だけを `public var` にする。ほかは `public let` か `public internal(set) var` にする |
| Kotlin の書く範囲 | `var` はどれも `private set` にする。画面は、`updateFields` などの `State` の関数か、`Shown` の関数で書く |
| 名前をそろえる | iOS と Android で、枠と中の値に同じ名前を使う |

枠の中身と、ほかの決まった並びは、次の部品で書く。

| 部品 | 使う所 | 使わない形 |
| --- | --- | --- |
| `ScreenEditable` | 画面が書いてよい値の型の印。`Fields` と `Presented` に付ける | 印の無い型を、画面に書かせる |
| `Shown<Value>` | 表示中のシート・確認・メニューを、1 つの値で持つ。`presented` に名前付きで並べる | 種類ごとの Bool。1 つの値と Bool の組 |
| `ModelTask` | 保存などの実行中の印と、二度押しの防ぎ。`task` の枠に置く | `isSaving`・`isWorking` などの手書きの Bool |
| `ErrorNotice` | 時間で消えるエラーの知らせ。`notices.error` に置く | `failureMessage` などの文字を、`State` に置く |
| `EditFlow`・`EditFlowSource` | 編集シートの閉じる・捨てる確認・保存・隠す・消すと、その結果 | 編集のモデルごとに書く、確認と保存の流れ |
| `editSheet`・`EditSheet` | 画面で、編集シートの確認一式と結果を受ける | 編集の画面ごとに並べる確認 |
| `Loadable<Value>` | 読み込み中・読めた・失敗を、1 つの値で持つ | 値と、`isLoaded`・`isListFailed` などの印の組 |
| `UndoNotice<Item>`・`ScreenWait` | 取り消しの知らせの値と、消すまでの時間を、モデルが持つ。`notices` に置く | 画面で時間を数える |
| `ObservationRound` | DB の見張りをやり直す回。回が進むと、見張りを始め直す | 見張りごとの、やり直しの印 |
| `TabScreen` | タブの外枠と、読めなかった時の画面 | タブごとに書く外枠 |
| 子の結果の受け口 | 子の画面の結果を、親のモデルの関数（`receive(...)`）で受ける | 画面が親の `state` に直に書く |

部品が無いアプリは、`code-screen` のスキルの土台から足す。土台に無い部品は、2 つ目の画面を書く前に `Shared` に括る。

## 重複

同じ形のコードは、2 つ目を書く前に括る。

| 場面 | すること |
| --- | --- |
| 書く前 | 似た画面・型・関数を、名前と役割で探す。アプリに共通の部品の一覧があれば、先に読む |
| 2 つ目を書く | 写さずに、共通の部品・関数・プロトコルの既定の実装に括り、両方から使う |
| 一覧を回す | 表・設定のキー・画面の並びを複数の所で使う時は、1 か所で定義して回す |
| 定型の並び | 画面の外枠・確認・見張りのような決まった並びは、1 つの部品か関数にして呼ぶ |
| 括った後 | `Shared` に置いたプロトコルは、共通の部品の一覧に使いどころと一緒に足す |
| 別の OS へ写す | 写す前に、元の側の重複を括る。括った形のまま写す |

共通の部品の一覧は、アプリの `docs/architecture-parts.md` である。形は、claude-config の `docs/app/ios-screens.md` にある。

## API の形

同じ役割の関数と型は、同じ形にそろえる。

| 対象 | 決まり |
| --- | --- |
| 引数 | 同じ役割の関数は、引数の名前・順・必須かどうかをそろえる |
| 戻り値 | 同じ役割の関数は、同じ型を返す。取り消せる削除は、どれも取り消しに使う値を返す |
| 対象が無い時 | 空の値・無い値・エラーを混ぜず、同じ役割の関数で 1 つに決める |
| エラーの型 | 名前を `<対象><役割>Error` の形にそろえる。見つからないなどの共通の理由は、共通の型で表す |
| 型付きの値 | ID・日付・色は、文字列や数に直さずに型のまま渡す。直すのは、保存と通信の直前だけにする |
| 2 つの場合 | 意味を読み取れない Bool の引数にせず、場合を表す型にする |
| 検証 | 入力の検証は、下書きの型が問題の一覧を返す形にそろえる |

## 置き場所

処理は、役割で置く層を決める。

| 対象 | 決まり |
| --- | --- |
| 計算 | 集計・並べ替え・検証は、画面に書かずに、画面を持たない層とモデルに置く |
| 文字列の組み立て | 金額・日付・文言の整形は、1 か所の型か関数に集める。画面の中で組み立てない |
| 数値 | 余白・角の丸み・時間・大きさで 2 か所以上に出る値は、DesignSystem の定数にする |
| 層の境目 | 下の層は上の層の言葉を持たない。画面の文言と並べ方を、保存の層に置かない |
| ファイルの大きさ | 1 つのファイルは 400 行までにする。超える前に、役割ごとのファイルに分ける |
| ファイルと型 | private でない型は、ファイルの名前で始める。名前の決まりは、言語ごとの rules にある |

## 守らせる仕組み

検査は `hooks/code-design-check.py` が行う。`.swift` と `.kt` を Edit・Write した後に走る。アプリの `make verify` は、追跡している全部のファイルに同じ検査をかける。

検査で止める数は次のとおりである。中身は claude-config の `docs/config/enforcement-design.md` にある。

| 数えるもの | 上限 |
| --- | --- |
| 1 つのファイルの行。テストも見る | 400 行 |
| Swift の 1 つのフォルダの、頭が同じファイル。通し番号のファイルは除く | 20 本 |
| Swift の `@Observable` のクラスと入れ子の `State` の `var` | 12 個 |
| Kotlin の 1 つのファイルと入れ子の `State` の、`mutableStateOf` の `var` | 12 個 |
| Swift の `@Observable` のクラスと、入れ子の `State` の Bool | 3 個 |
| Kotlin の入れ子の `State` の、`mutableStateOf` の Boolean | 3 個 |
| Swift の `@Observable` のクラスの `didSet` と `willSet` | 2 個 |
| モデルの直下の `var` と、Kotlin のモデルの直下の `mutableStateOf` | 0 個 |
| まとまりのモデルと、入れ子の `State`・`Input` の `didSet` と `willSet` | 0 個 |
| 別のファイルと続けて重なる、名前だけが違う同じ形の行。テストは除く | 19 行 |

今ある外れは、アプリの `.claude/code-design-baseline.txt` に書いて見送れる。基準線に無い外れと、増えた数は NG になる。直った外れの行は消す。

| 場面 | すること |
| --- | --- |
| 基準線を作り直す | `code-design-check.py --write-baseline` に直したファイルを渡す。渡したファイルの行だけを書き直し、無いファイルの行は消す |
| 検査のコマンドを組んでいない | `make verify` は組んでから見る。フックは、知らせて飛ばす |
