#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"
source "$(dirname "$0")/../support/hook_fixtures.sh"

hook_case swift-style-check 2 "&& のある三項演算子を 1 行に書けば止める" "$work/Case.swift" $'var a: Int {\n    b && c ? 1 : 2\n}' "Case.swift:2: 条件に && か ||"
hook_case swift-style-check 0 "&& のある三項演算子を折り返せば通る" "$work/Case.swift" $'var a: Int {\n    b && c\n        ? 1\n        : 2\n}'
hook_case swift-style-check 0 "条件が 1 つの三項演算子は 1 行で通る" "$work/Case.swift" $'var a: Int {\n    b ? 1 : 2\n}'
hook_case swift-style-check 0 "三項演算子の条件の外にある && は見ない" "$work/Case.swift" $'func a() {\n    if b && c { d = e ? 1 : 2 }\n    f(g && h, i ? 1 : 2)\n}'
hook_case swift-style-check 2 "代入の後ろの条件にある && で止める" "$work/Case.swift" $'func a() {\n    b = c == d && e ? 1 : 2\n}' "Case.swift:2: 条件に && か ||"
hook_case swift-style-check 0 "文字列とコメントの中の && と ? は見ない" "$work/Case.swift" $'let a = "x && y ? 1 : 2" // b || c ? 1 : 2'

hook_case swift-style-check 2 "比べる式の途中で切れたメンバーの参照を止める" "$work/Case.swift" $'func a() {\n    b = c == d && e == f\n        .g\n}' "Case.swift:2: 式の途中が整形で切れている"
hook_case swift-style-check 2 "< の後ろで切れた式も止める" "$work/Case.swift" $'func a() {\n    let b = c || d.e(f) < g\n        .e(h)\n}' "Case.swift:2: 式の途中が整形で切れている"
hook_case swift-style-check 0 "let で名前を付けて分ければ通る" "$work/Case.swift" $'func a() {\n    let g = f.g\n    b = c == d && e == g\n}'
hook_case swift-style-check 0 "#if の条件の後ろのモディファイアは見ない" "$work/Case.swift" $'var a: some View {\n    Text("a")\n    #if DEBUG || TESTING\n        .padding()\n    #endif\n}'
hook_case swift-style-check 0 "代入の右から始まるメソッドのつなぎは通る" "$work/Case.swift" $'func a() {\n    let b = items\n        .filter { $0.c }\n}'

hook_case swift-style-check 2 "else if の条件を , で折り返せば止める" "$work/Case.swift" $'func a() {\n    if b {\n    } else if c,\n              d {\n    }\n}' "Case.swift:3: else if の条件は 1 つ"
hook_case swift-style-check 2 "else if の条件を , で 1 行に並べても止める" "$work/Case.swift" $'func a() {\n    if b {\n    } else if let c, d {\n    }\n}' "Case.swift:3: else if の条件は 1 つ"
hook_case swift-style-check 0 "else if の条件が 1 つなら通る" "$work/Case.swift" $'func a() {\n    if b, c {\n    } else if d {\n    }\n}'
hook_case swift-style-check 0 "else if の条件の括弧の中の , は見ない" "$work/Case.swift" $'func a() {\n    if b {\n    } else if f(c, d) {\n    }\n}'

hook_case swift-style-check 2 "引数が 1 つの宣言を、収まるのに折り返せば止める" "$work/Case.swift" $'func a(\n    b: Int\n) {}' "Case.swift:1: 引数が 1 つの宣言"
hook_case swift-style-check 0 "引数が 1 つの宣言を 1 行に書けば通る" "$work/Case.swift" $'func a(b: Int) {}'
hook_case swift-style-check 0 "引数が 2 つの宣言は折り返して通る" "$work/Case.swift" $'func a(\n    b: Int,\n    c: Int\n) {}'
exact=$(printf 'x%.0s' {1..84})
hook_case swift-style-check 2 "1 行にするとちょうど 100 字の宣言を折り返せば止める" "$work/Case.swift" "func a(
    ${exact}: Int
) {}" "Case.swift:1: 引数が 1 つの宣言"
long=$(printf 'x%.0s' {1..85})
hook_case swift-style-check 0 "1 行にすると 101 字になる宣言は折り返して通る" "$work/Case.swift" "func a(
    ${long}: Int
) {}"

hook_case swift-style-check 2 "引数が 2 つの self.init を 1 行に書けば止める" "$work/Case.swift" $'init() {\n    self.init(a: 1, b: 2)\n}' "Case.swift:2: 引数が 2 つ以上の self.init"
hook_case swift-style-check 2 "末尾のクロージャを付けた super.init も止める" "$work/Case.swift" $'init() {\n    super.init(a: 1, b: f(c, d)) {\n        e()\n    }\n}' "Case.swift:2: 引数が 2 つ以上の self.init"
hook_case swift-style-check 0 "引数が 1 つの self.init は 1 行で通る" "$work/Case.swift" $'init() {\n    self.init(a: f(b, c))\n}'
hook_case swift-style-check 0 "折り返した self.init は通る" "$work/Case.swift" $'init() {\n    self.init(\n        a: 1,\n        b: 2\n    )\n}'

hook_case swift-style-check 2 "折り返した引数を 1 行に 2 つ並べれば止める" "$work/Case.swift" $'func a() {\n    b(\n        c: 1, d: 2,\n        e: 3\n    )\n}' "Case.swift:3: 折り返した引数は、1 行に 1 つずつ"
hook_case swift-style-check 2 "最後の行に 2 つ並べても止める" "$work/Case.swift" $'func a() {\n    b(\n        c: 1,\n        d: 2, e: 3\n    )\n}' "Case.swift:4: 折り返した引数は、1 行に 1 つずつ"
hook_case swift-style-check 0 "引数の中の呼び出しの , は見ない" "$work/Case.swift" $'func a() {\n    b(\n        c: f(g: 1, h: 2),\n        d: 2\n    )\n}'

hook_case swift-style-check 2 "収まる条件 1 つの guard を折り返せば止める" "$work/Case.swift" $'func a() {\n    guard\n        let b = c()\n    else {\n        return\n    }\n}' "Case.swift:3: 条件が 1 つの guard"
hook_case swift-style-check 0 "条件が 2 つの guard は折り返して通る" "$work/Case.swift" $'func a() {\n    guard\n        let b,\n        let c\n    else {\n        return\n    }\n}'
hook_case swift-style-check 0 "1 行に収まらない条件の guard は折り返して通る" "$work/Case.swift" $'func a() {\n    guard\n        let b = c(\n            d: 1,\n            e: 2\n        )\n    else {\n        return\n    }\n}'

hook_case swift-style-check 2 "$ で束縛を作らない @Bindable を止める" "$work/Case.swift" $'struct A: View {\n    @Bindable var model: M\n}' "Case.swift:2: $ で束縛を作らない値"
printf '%s\n' 'extension Case {' '    var b: some View {' '        C(text: $model.text)' '    }' '}' > "$work/Case+Parts.swift"
hook_case swift-style-check 0 "同じ型の別のファイルで $ の束縛を作る @Bindable は通る" "$work/Case.swift" $'struct Case: View {\n    @Bindable var model: M\n}'
rm -f "$work/Case+Parts.swift"
hook_case swift-style-check 0 "$ で束縛を作る @Bindable は通る" "$work/Case.swift" $'struct A: View {\n    @Bindable var model: M\n\n    var body: some View {\n        B(text: $model.text)\n    }\n}'

hook_case swift-style-check 2 "同じ型の 1 行のビューの間に空行があれば止める" "$work/Case.swift" $'var a: some View {\n    VStack {\n        Text("a")\n\n        Text("b")\n    }\n}' "Case.swift:5: 同じ型の 1 行のビュー"
hook_case swift-style-check 0 "同じ型の 1 行のビューを続けて書けば通る" "$work/Case.swift" $'var a: some View {\n    HStack {\n        Text("a")\n        Text("b")\n    }\n}'
hook_case swift-style-check 2 "型が変わるビューの間に空行が無ければ止める" "$work/Case.swift" $'var a: some View {\n    HStack {\n        Text("a")\n        Spacer()\n    }\n}' "Case.swift:4: 型が変わるビュー"
hook_case swift-style-check 2 "複数行のビューを含む並びに空行が無ければ止める" "$work/Case.swift" $'var a: some View {\n    VStack {\n        Text("a")\n            .bold()\n        Text("b")\n    }\n}' "Case.swift:5: 型が変わるビュー"
hook_case swift-style-check 0 "型が変わるビューの間に空行があれば通る" "$work/Case.swift" $'var a: some View {\n    HStack {\n        Text("a")\n\n        Spacer()\n    }\n}'
hook_case swift-style-check 0 "let を含むビューの並びは見ない" "$work/Case.swift" $'#Preview {\n    let a = 1\n    Text("a")\n}'

hook_case swift-style-check 0 "補間の中の入れ子の文字列も、文字列として見ない" "$work/Case.swift" 'let a = "\(c ? "x && y ? 1 : 2" : "z")"'
hook_case swift-style-check 2 "補間のある文字列の後ろの三項演算子は見る" "$work/Case.swift" $'let a = "\\(b)"; let c = d && e ? 1 : 2' "Case.swift:1: 条件に && か ||"

hook_case swift-style-check 2 "var の後に空行なしで let を置けば止める" "$work/Case.swift" $'struct A {\n    public var b = 1\n    let c: Int\n}' "Case.swift:3: 保存プロパティのまとまり"
hook_case swift-style-check 2 "let の後に空行なしで private let を置けば止める" "$work/Case.swift" $'struct A {\n    let b: Int\n    private let c: Int\n}' "Case.swift:3: 保存プロパティのまとまり"
hook_case swift-style-check 2 "extension の中でも、プロパティラッパーが変われば止める" "$work/Case.swift" $'extension A {\n    @State private var b = 1\n    private var c = 2\n}' "Case.swift:3: 保存プロパティのまとまり"
hook_case swift-style-check 2 "static と static でないものの間に空行が無ければ止める" "$work/Case.swift" $'struct A {\n    static let b = 1\n    let c = 2\n}' "Case.swift:3: 保存プロパティのまとまり"
hook_case swift-style-check 2 "didSet を持つプロパティは保存プロパティとして見る" "$work/Case.swift" $'struct A {\n    var b = 1 {\n        didSet {}\n    }\n    let c = 2\n}' "Case.swift:5: 保存プロパティのまとまり"
hook_case swift-style-check 0 "まとまりの間に空行があれば通る" "$work/Case.swift" $'struct A {\n    public var b = 1\n\n    let c: Int\n}'
hook_case swift-style-check 0 "同じまとまりが続けば通る" "$work/Case.swift" $'struct A {\n    public var b = 1\n    public var c = 2\n\n    static let d = 3\n    static let e = 4\n}'
hook_case swift-style-check 0 "計算プロパティを挟めば見ない" "$work/Case.swift" $'struct A {\n    var b = 1\n    var c: Int { 2 }\n    let d = 3\n}'
hook_case swift-style-check 0 "関数の中の let と var は見ない" "$work/Case.swift" $'struct A {\n    func a() {\n        var b = 1\n        let c = 2\n    }\n}'
hook_case swift-style-check 0 "class func の中の let と var は見ない" "$work/Case.swift" $'final class A: XCTestCase {\n    override class func setUp() {\n        let b = 1\n        var c = 2\n        c += b\n    }\n}'
hook_case swift-style-check 0 "class var の getter の中の let と var は見ない" "$work/Case.swift" $'final class A {\n    class var shared: Int {\n        let b = 1\n        var c = 2\n        c += b\n        return c\n    }\n}'
hook_case swift-style-check 0 "囲みのコメントの入れ子の /*/ で閉じたことにしない" "$work/Case.swift" $'var a: Int {\n    /* /*/ */ b && c ? 1 : 2 */\n    d\n}'
printf 'let a = 1\n\xff\xfe\n' >"$work/Broken.swift"
verify_case swift-style-check "$work/Broken.swift" 2 "NG フックが確かめられなかったので止める（swift-style-check: UnicodeDecodeError" "verify から呼ぶ時は、読めないファイルで落ちたら NG の行で止める"
run swift-style-check 0 "swift-style-check: フックとして呼ぶ時は、読めないファイルで落ちても止めずに知らせる" "$(file_call "$work/Broken.swift")" "UnicodeDecodeError"

finish
