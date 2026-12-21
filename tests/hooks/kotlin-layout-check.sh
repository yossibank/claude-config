#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"
source "$(dirname "$0")/../support/hook_fixtures.sh"

printf 'fun a() = 1\n' >"$work/Build.kt"
check "kotlin-layout を組める" env HOME="$work/home" bash "$hooks" kotlin-layout-check "$work/Build.kt"

kotlin_cases="$work/kotlin-cases"
kotlin_count=0

kotlin_case() {
    local dir
    kotlin_count=$((kotlin_count + 1))
    dir="$kotlin_cases/$kotlin_count"
    mkdir -p "$dir"
    printf '%s\n' "$3" >"$dir/Case.kt"
    printf '%s\n' "$1" >"$dir/expect"
    printf '%s\n' "$2" >"$dir/label"
    printf '%s\n' "${4:-}" >"$dir/want"
}

kotlin_check_all() {
    local n dir out
    out=$(py_test "$kotlin_cases" "$kotlin_count" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
from hooks.kotlin_layout_check import runner

folder, count = sys.argv[2], int(sys.argv[3])
paths = [f"{folder}/{n}/Case.kt" for n in range(1, count + 1)]
layout, skipped = runner.check_kotlin_layout(paths, True)
for n, path in enumerate(paths, 1):
    with open(f"{folder}/{n}/found.txt", "w", encoding="utf-8") as file:
        for line, message in layout.get(path, []):
            file.write(f"Case.kt:{line}: {message}\n")
EOF
    )
    match "kotlin-layout-check: 全部の case のファイルを 1 回で検査できる" "$out" ""
    for ((n = 1; n <= kotlin_count; n++)); do
        dir="$kotlin_cases/$n"
        if [[ $(<"$dir/expect") == 2 ]]; then
            expect_status 0 "$(<"$dir/want")" "kotlin-layout-check: $(<"$dir/label")" cat "$dir/found.txt"
        else
            refute "kotlin-layout-check: $(<"$dir/label")" test -s "$dir/found.txt"
        fi
    done
}

long_function() {
    local out=$'fun a() {\n' i
    for ((i = 0; i < $1 - 2; i++)); do out+=$'    b()\n'; done
    printf '%s' "${out}}"
}

when_table() {
    local out=$'fun a(i: Int): Int = when (i) {\n' i
    for ((i = 0; i < $1; i++)); do out+="    ${i} -> ${i}"$'\n'; done
    printf '%s' "${out}    else -> 0"$'\n}'
}


kotlin_case 2 "K1: private の値の後に公開の関数を置けば止める" $'private val a = 1\n\nfun b() = a' "Case.kt:3: K1: ファイルの区画の順が違う。「公開と internal の値・拡張・関数」は「private の値」より前に置く"
kotlin_case 2 "K1: 公開の const をファイルの型の後に置けば止める" $'class Case\n\nconst val LIMIT = 1' "Case.kt:3: K1: ファイルの区画の順が違う。「公開の const」は「ファイルの名前の型」より前に置く"
kotlin_case 2 "K1: @Preview の後に宣言を置けば止める" $'@Preview\n@Composable\nprivate fun CasePreview() {}\n\nfun a() = 1' "Case.kt:5: K1: ファイルの区画の順が違う。「公開と internal の値・拡張・関数」は「@Preview」より前に置く"
kotlin_case 0 "K1: const・型・ほかの型・公開・private・private の値・@Preview の順なら通る" $'const val LIMIT = 1\n\nclass Case\n\nclass Other\n\nfun Case.a() = 1\n\nprivate fun b() = 2\n\nprivate val c = 3\n\n@Preview\n@Composable\nprivate fun CasePreview() {}'

kotlin_case 2 "K2: 拡張だけのファイルで、internal の後に公開を置けば止める" $'internal fun Case.a() = 1\n\nfun Case.b() = 2' "Case.kt:3: K2: 拡張だけのファイルは、公開・internal・private の順に並べる"
kotlin_case 0 "K2: 公開・internal・private の順なら通る" $'fun Case.a() = 1\n\ninternal fun Case.b() = 2\n\nprivate fun Case.c() = 3'

kotlin_case 2 "K3: 関数の後に保存プロパティを置けば止める" $'class Case {\n    fun a() = 1\n\n    val b = 2\n}' "Case.kt:4: K3: クラスの中の順が違う。「保存プロパティと要求」は「公開の関数と計算プロパティ」より前に置く"
kotlin_case 2 "K3: 入れ子の型の後に保存プロパティを置けば止める" $'class Case {\n    class Row\n\n    val a = 1\n}' "Case.kt:4: K3: クラスの中の順が違う。「保存プロパティと要求」は「入れ子の型」より前に置く"
kotlin_case 2 "K3: private の関数の後に公開の関数を置けば止める" $'class Case {\n    private fun a() = 1\n\n    fun b() = 2\n}' "Case.kt:4: K3: クラスの中の順が違う。「公開の関数と計算プロパティ」は「private の関数と計算プロパティ」より前に置く"
kotlin_case 2 "K3: 画面のモデルの値の順が違えば止める" $'class Case {\n    val output = 1\n    val state = 2\n}' "Case.kt:3: K3: 画面のモデルの値は、state・input・output・dependencies の順に並べる"
kotlin_case 2 "K3: まとまりの型の順が違えば止める" $'class Case {\n    class Output\n\n    class State\n}' "Case.kt:4: K3: まとまりの型は、State・Input・Output・Dependencies の順に並べる"
kotlin_case 0 "K3: 保存・init・入れ子の型・override・公開・internal・private・companion の順なら通る" $'class Case(private val x: Int) : Base() {\n    val state = 1\n    val input = 2\n\n    private val dependencies = 3\n\n    init {\n        start()\n    }\n\n    class State\n\n    override fun a() = 1\n\n    val total: Int\n        get() = x\n\n    val doubled by lazy { x * 2 }\n\n    fun b() = 2\n\n    internal fun c() = 3\n\n    private fun d() = 4\n\n    companion object {\n        const val LIMIT = 1\n    }\n}'

kotlin_case 2 "K4: 入れ子が 3 段になれば止める" $'class Case {\n    class A {\n        class B {\n            class C\n        }\n    }\n}' "Case.kt:4: K4: 入れ子の型は 2 段までにする"
kotlin_case 0 "K4: 入れ子が 2 段ちょうどなら通る" $'class Case {\n    class A {\n        class B\n    }\n}'

kotlin_case 2 "K6: 複数行の宣言の後に空行が無ければ止める" $'class Case {\n    val a = listOf(\n        1,\n    )\n    val b = 2\n}' "Case.kt:5: K6: 複数行の宣言の前後には、空行を入れる"
kotlin_case 2 "K6: 1 行の宣言を複数行の宣言の後に置けば止める" $'class Case {\n    val a = listOf(\n        1,\n    )\n\n    val b = 2\n}' "Case.kt:6: K6: 1 行の宣言は、同じまとまりの複数行の宣言より前に置く"
kotlin_case 2 "K6: 同じまとまりの 1 行の宣言の間に空行があれば止める" $'class Case {\n    val a = 1\n\n    val b = 2\n}' "Case.kt:4: K6: 同じまとまりの 1 行の宣言の間に、空行を入れない"
kotlin_case 2 "K6: internal set の付いた 2 行の宣言は、複数行に数える" $'class Case {\n    var a by mutableStateOf(0)\n        internal set\n    var b by mutableStateOf(1)\n        internal set\n}' "Case.kt:4: K6: 複数行の宣言の前後には、空行を入れる"
kotlin_case 0 "K6: まとまりが変わる所の空行と、1 行を先にした並びは通る" $'class Case {\n    val a = 1\n    val b = 2\n\n    val c = listOf(\n        3,\n    )\n\n    private val d = 4\n}'

kotlin_case 2 "K7: 1 行の文が 3 つまでのブロックに空行があれば止める" $'fun a() {\n    b()\n\n    c()\n}' "Case.kt:4: K7: 1 行の文が 3 つまでのブロックには、空行を入れない"
kotlin_case 2 "K7: 同じ段落の 1 行の文の間に空行があれば止める" $'fun a() {\n    b()\n    c()\n\n    d()\n    e()\n}' "Case.kt:5: K7: 同じ段落の 1 行の文の間に、空行を入れない"
kotlin_case 2 "K7: 準備と実行の間に空行が無ければ止める" $'fun a() {\n    val b = 1\n    c(b)\n    d()\n    e()\n}' "Case.kt:3: K7: 段落（準備・実行・出口）が変わる所には、空行を入れる"
kotlin_case 2 "K7: 複数行の文の前に空行が無ければ止める" $'fun a() {\n    b()\n    if (c) {\n        d()\n    }\n}' "Case.kt:3: K7: 複数行の文の前後には、空行を入れる"
kotlin_case 2 "K7: val の並びと return だけのブロックに空行があれば止める" $'fun a(): Int {\n    val b = 1\n    val c = 2\n    val d = 3\n\n    return b + c + d\n}' "Case.kt:6: K7: 1 行の val の並びと最後の return だけのブロックには、空行を入れない"
kotlin_case 2 "K7: 値を返すラムダの最後の式の前に空行が無ければ止める" $'fun a(items: List<Int>) = items.map { item ->\n    val b = item + 1\n    b * 2\n}' "Case.kt:3: K7: 値を返すブロックの最後の式の前には、空行を入れる"
kotlin_case 2 "K7: 値を返す when の分岐の最後の式の前に空行が無ければ止める" $'fun a(c: Boolean): Int = when (c) {\n    true -> {\n        val b = 1\n        b + 1\n    }\n\n    false -> 0\n}' "Case.kt:4: K7: 値を返すブロックの最後の式の前には、空行を入れる"
kotlin_case 0 "K7: 値を返すブロックは、最後の式の前に空行を入れれば通る" $'fun a(items: List<Int>) = items.map { item ->\n    val b = item + 1\n\n    b * 2\n}'
kotlin_case 0 "K7: 代入と呼び出しは、同じ段落として続けて書ける" $'fun a() {\n    val b = 1\n\n    c = b\n    d()\n    e = b\n    f()\n\n    return\n}'
kotlin_case 0 "K7: super の呼び出しは、短いブロックでも空行で分ける" $'class Case : Base() {\n    override fun a() {\n        super.a()\n\n        b()\n    }\n}'
kotlin_case 0 "K7: init の代入の間の空行は見ない" $'class Case {\n    init {\n        a = 1\n\n        b = 2\n        c = 3\n        d = 4\n    }\n}'
kotlin_case 0 "K7: 画面を組み立てるラムダは見ない" $'@Composable\nfun Case() {\n    Column {\n        Text("a")\n\n        Text("b")\n    }\n}'
kotlin_case 0 "K7: 値を返すか分からないラムダの最後の式の前は見ない" $'fun a() = transaction {\n    val b = 1\n\n    b + 1\n}'

kotlin_case 2 "K8: 61 行の関数は止める" "$(long_function 61)" "Case.kt:1: K8: 1 つの関数は 60 行までにする"
kotlin_case 0 "K8: 60 行ちょうどの関数は通る" "$(long_function 60)"
kotlin_case 0 "K8: 全部の分岐が 1 行の when の表は、長くても通る" "$(when_table 70)"

kotlin_case 2 "K9: 組み立ての後に効果を置けば止める" $'@Composable\nfun Case() {\n    Text("a")\n\n    LaunchedEffect(Unit) {\n        load()\n    }\n}' "Case.kt:5: K9: Composable の本体は、持つ val・派生の val・効果・組み立ての順に並べる。「効果」は「組み立て」より前に置く"
kotlin_case 2 "K9: 派生の val の後に remember の val を置けば止める" $'@Composable\nfun Case(a: Int) {\n    val b = a + 1\n    val c = remember { 1 }\n\n    Text("$b$c")\n}' "Case.kt:4: K9: Composable の本体は、持つ val・派生の val・効果・組み立ての順に並べる。「持つ val」は「派生の val」より前に置く"
kotlin_case 2 "K9: returnValue という名前を含む if も、組み立てとして順を見る" $'@Composable\nfun Case(returnValue: Boolean) {\n    if (returnValue) {\n        Text("a")\n    }\n\n    LaunchedEffect(Unit) {\n        load()\n    }\n}' "Case.kt:7: K9:"
kotlin_case 0 "K9: 持つ val・派生の val・効果・組み立ての順なら通る" $'@Composable\nfun Case(a: Int) {\n    val c = remember { 1 }\n    val b = a + c\n\n    LaunchedEffect(Unit) {\n        load()\n    }\n\n    Text("$b")\n}'
kotlin_case 0 "K3: interface の本体の無い要求は、保存プロパティと同じ先頭に置ける" $'interface Case {\n    val icon: Int\n\n    fun validate()\n\n    fun total(): Int = icon + 1\n}'
kotlin_case 2 "K3: interface の要求を、既定の実装の後に置けば止める" $'interface Case {\n    fun total(): Int = icon + 1\n\n    val icon: Int\n}' "K3: クラスの中の順が違う。「保存プロパティと要求」は「公開の関数と計算プロパティ」より前に置く"

kotlin_check_all

verify_stop="Case.kt:3: K1: ファイルの区画の順が違う。「公開と internal の値・拡張・関数」は「private の値」より前に置く"
hook_case kotlin-layout-check 2 "フックとして呼ぶと、外れで止める" "$work/Case.kt" $'private val a = 1\n\nfun b() = a' "$verify_stop"
hook_case kotlin-layout-check 0 "フックとして呼ぶと、並びが合っていれば通る" "$work/Case.kt" $'fun a() = 1\n\nprivate fun b() = 2'
hook_case kotlin-layout-check 0 "test のフォルダの下は見ない" "$work/src/test/Case.kt" $'class Case {\n    fun a() = 1\n\n    val b = 2\n}'
hook_case kotlin-layout-check 0 ".claude の下は見ない" "$app/.claude/Case.kt" $'class Case {\n    fun a() = 1\n\n    val b = 2\n}'

base="$work/base"
mkdir -p "$base/src"
git -C "$base" init -q
printf 'class Case {\n    fun a() = 1\n\n    val b = 2\n}\n' >"$base/src/Case.kt"
bash "$hooks" kotlin-layout-check --write-baseline "$base/src/Case.kt" </dev/null >/dev/null 2>&1
check "--write-baseline は、今ある外れを基準線に書く" grep -q 'src/Case.kt: K3' "$base/.claude/kotlin-layout-baseline.txt"

fixes="$work/fixes"
mkdir -p "$fixes/.git"
git -C "$fixes" init -q
fix_count=0

fix_case() {
    local dir
    fix_count=$((fix_count + 1))
    dir="$fixes/$fix_count"
    mkdir -p "$dir"
    printf '%s\n' "$2" >"$dir/Case.kt"
    printf '%s\n' "$1" >"$dir/label"
    printf '%s' "$3" >"$dir/want"
}

fix_case "要らない空行を消す" $'fun a() {\n    b()\n\n    c()\n}' $'    b()\n    c()'
fix_case "要る空行を足す" $'fun a() {\n    val b = 1\n    c(b)\n    d()\n    e()\n}' $'    val b = 1\n\n    c(b)'
fix_case "値を返すブロックの最後の式の前に空行を足す" $'fun a(items: List<Int>) = items.map { item ->\n    val b = item + 1\n    b * 2\n}' $'    val b = item + 1\n\n    b * 2'
fix_case "同じまとまりの宣言の間の空行を消す" $'class Case {\n    val a = 1\n\n    val b = 2\n}' $'    val a = 1\n    val b = 2'
fix_case "ファイルの区画を並べ替え、コメントも一緒に動かす" $'private val a = 1\n\n// 説明\nfun b() = a' $'// 説明\nfun b() = a\n\nprivate val a = 1'
fix_case "クラスの中を並べ替える" $'class Case {\n    private fun a() = 1\n\n    class Row\n\n    fun b() = 2\n}' $'    class Row\n\n    fun b() = 2\n\n    private fun a() = 1'
mkdir -p "$fixes/init" "$fixes/crlf"
printf 'class Case {\n    init {\n        a()\n    }\n\n    val b = 1\n}\n' >"$fixes/init/Case.kt"
printf 'class Case {\r\n    fun a() {\r\n        b()\r\n    }\r\n    fun c() {\r\n        d()\r\n    }\r\n}\r\n' >"$fixes/crlf/Case.kt"

fix_paths=("$fixes/init/Case.kt" "$fixes/crlf/Case.kt")
for ((n = 1; n <= fix_count; n++)); do fix_paths+=("$fixes/$n/Case.kt"); done
bash "$hooks" kotlin-layout-check --fix "${fix_paths[@]}" </dev/null >/dev/null 2>&1
out=$(bash "$hooks" kotlin-layout-check "${fix_paths[@]}" </dev/null 2>&1)
for ((n = 1; n <= fix_count; n++)); do
    refute "--fix: $(<"$fixes/$n/label")（外れが無くなる）" grep -qF "$fixes/$n/Case.kt" <<<"$out"
    expect_status 0 "$(<"$fixes/$n/want")" "--fix: $(<"$fixes/$n/label")（直した形）" cat "$fixes/$n/Case.kt"
done
check "--fix: 値を作る順が変わる並べ替えはしない" grep -q $'^    init {' <(head -2 "$fixes/init/Case.kt")
refute "--fix: CRLF のファイルは、CRLF のまま直す" grep -q $'[^\r]$' "$fixes/crlf/Case.kt"
check "--fix: CRLF のファイルにも空行を足す" grep -qx $'\r' "$fixes/crlf/Case.kt"

printf '#!/bin/bash\necho 壊れた理由 >&2\nexit 3\n' >"$work/broken-layout"
printf '#!/bin/bash\nsleep 5\n' >"$work/slow-layout"
chmod +x "$work/broken-layout" "$work/slow-layout"
out=$(py_test "$work/broken-layout" "$work/slow-layout" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
import hook_layout
import subprocess

base = [sys.argv[2]]
try:
    hook_layout.run("kotlin-layout", base, ["a.kt"])
except RuntimeError as error:
    print("失敗:", error)
base = [sys.argv[3]]
hook_layout.RUN_TIMEOUT = 1
try:
    hook_layout.run("kotlin-layout", base, ["a.kt"])
except subprocess.TimeoutExpired:
    print("時間切れ")
EOF
)
match "kotlin-layout-check: 検査の実行が落ちたら、終了コードと stderr を文に入れる" "$out" "*失敗: kotlin-layout が終了コード 3 で終わった:*壊れた理由*"
match "kotlin-layout-check: 検査の実行に時間切れがある" "$out" "*時間切れ*"

printf '#!/bin/bash\necho "$#" >>"$0.calls"\nfor path in "$@"; do echo "$path:1: K1: 外れ"; done\n' >"$work/counting-layout"
chmod +x "$work/counting-layout"
out=$(py_test "$work/counting-layout" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
import hook_layout

script = sys.argv[2]
calls = script + ".calls"


def sizes(call, count):
    if os.path.exists(calls):
        os.remove(calls)
    result = call(script, [script], [f"p{n}.kt" for n in range(count)])
    with open(calls, encoding="utf-8") as file:
        return file.read().split(), result


for count in (200, 201, 450):
    called, found = sizes(hook_layout.run, count)
    print(count, called, len(found))
called, _ = sizes(lambda *args: hook_layout.fix(*args), 201)
print("fix", called)
EOF
)
match "kotlin-layout-check: 上限 200 本ちょうどのパスは、1 回で渡す" "$(nth 1 "$out")" "200 \['200'\] 200"
match "kotlin-layout-check: 201 本のパスは、200 本と 1 本に分けて渡す" "$(nth 2 "$out")" "201 \['200', '1'\] 201"
match "kotlin-layout-check: 450 本のパスを分けて渡しても、全部のパスの結果を返す" "$(nth 3 "$out")" "450 \['200', '200', '50'\] 450"
match "kotlin-layout-check: --fix のパスも 200 本ずつに分け、毎回 --fix を付ける" "$(nth 4 "$out")" "fix \['201', '2'\]"

noktlint=$(minimal_path "$work/noktlint" python3 dirname tr git)
printf 'class Case {\n    fun a() = 1\n\n    val b = 2\n}\n' >"$work/NoKtlint.kt"
out=$(file_call "$work/NoKtlint.kt" | PATH="$noktlint" /bin/bash "$hooks" kotlin-layout-check 2>&1; echo "exit $?")
match "kotlin-layout-check: ktlint が無ければ、止めずに systemMessage で知らせる" "$out" '{"systemMessage": "ktlint が無いので、Kotlin の並びの検査を飛ばした。ktlint を入れる"}'$'\n'"exit 0"
out=$(PATH="$noktlint" /bin/bash "$hooks" kotlin-layout-check "$work/NoKtlint.kt" </dev/null 2>&1; echo "exit $?")
match "kotlin-layout-check: verify から呼んで ktlint が無ければ、NG で止める" "$out" "*ktlint が無いので、Kotlin の並びを確かめられない*exit 2"

out=$(py_test "$work" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
from hooks.kotlin_layout_check import runner

runner.CLASSES = os.path.join(sys.argv[2], "no-classes")
runner.STAMP = os.path.join(sys.argv[2], "no-stamp.txt")
layout, skipped = runner.check_kotlin_layout(["a.kt"], False)
print("フック:", layout, skipped == runner.STALE_MESSAGE)
try:
    runner.build("a.jar", None)
except RuntimeError as error:
    print("失敗:", error)
EOF
)
match "kotlin-layout-check: 組んでいない時は、フックとして呼ぶと検査を飛ばす" "$out" "*フック: {} True*"
match "kotlin-layout-check: javac が無ければ、組まずに理由を RuntimeError にする" "$out" "*失敗: javac が無いので、kotlin-layout を組めない*"
check "kotlin-layout-check: 組めない時も、組んだ物を壊さない" test -e "$root/lib/hooks/kotlin_layout_check/.build/classes/LayoutCommand.class"

finish