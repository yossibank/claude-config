#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"
source "$(dirname "$0")/../support/hook_fixtures.sh"

hook_case kotlin-style-check 2 "1 行の val と return の間に空行があれば止める" "$work/Case.kt" $'fun a(): Int {\n    val b = 1\n    val c = 2\n\n    return b + c\n}' "Case.kt:5: 1 行の val の並び"
hook_case kotlin-style-check 0 "1 行の val と return を続けて書けば通る" "$work/Case.kt" $'fun a(): Int {\n    val b = 1\n    val c = 2\n    val d = 3\n    return b + c + d\n}'
hook_case kotlin-style-check 0 "return で始まる名前への代入は return と数えない" "$work/Case.kt" $'fun a() {\n    val b = 1\n\n    returnValue = b\n}'

hook_case kotlin-style-check 2 "if で抜けた後に空行が無ければ止める" "$work/Case.kt" $'fun a() {\n    if (b) {\n        return\n    }\n    c()\n}' "Case.kt:5: 早く抜ける行"
hook_case kotlin-style-check 0 "if で抜けた後に空行があれば通る" "$work/Case.kt" $'fun a() {\n    if (b) {\n        return\n    }\n\n    c()\n}'
hook_case kotlin-style-check 2 "長いブロックで ?: return の後に空行が無ければ止める" "$work/Case.kt" $'fun a() {\n    val b = c ?: return\n    d(b)\n    e()\n    f()\n}' "Case.kt:3: 早く抜ける行"
hook_case kotlin-style-check 0 "?: return の val が続き、処理の前に空行があれば通る" "$work/Case.kt" $'fun a() {\n    val b = c ?: return\n    val d = e ?: return\n\n    f(b, d)\n    g()\n}'
hook_case kotlin-style-check 0 "?: return の val の後に最後の return が続く長いブロックは通る" "$work/Case.kt" $'fun a(): Int {\n    val p = 1\n    val q = 2\n    val b = c ?: return 0\n    return p + q + b\n}'
hook_case kotlin-style-check 0 "1 行の文が 3 つまでのブロックの ?: return は見ない" "$work/Case.kt" $'fun a() {\n    val b = c ?: return\n    d(b)\n}'

hook_case kotlin-style-check 2 "同じ Composable の 1 行の呼び出しの間に空行があれば止める" "$work/Case.kt" $'fun A() {\n    Row {\n        Chip("a")\n\n        Chip("b")\n    }\n}' "Case.kt:5: 同じ Composable の 1 行"
hook_case kotlin-style-check 0 "同じ Composable の 1 行の呼び出しを続けて書けば通る" "$work/Case.kt" $'fun A() {\n    Row {\n        Chip("a")\n        Chip("b")\n    }\n}'
hook_case kotlin-style-check 2 "Composable が変わる並びに空行が無ければ止める" "$work/Case.kt" $'fun A() {\n    Row {\n        Title()\n        Spacer(modifier = Modifier.weight(1f))\n    }\n}' "Case.kt:4: Composable が変わる並び"
hook_case kotlin-style-check 2 "引数を折り返した並びでも見る" "$work/Case.kt" $'fun A() {\n    Column(\n        modifier = Modifier,\n    ) {\n        Title()\n        Days()\n    }\n}' "Case.kt:6: Composable が変わる並び"
hook_case kotlin-style-check 0 "Composable が変わる並びに空行があれば通る" "$work/Case.kt" $'fun A() {\n    Row {\n        Title()\n\n        Days()\n    }\n}'
hook_case kotlin-style-check 0 "val を含む並びは見ない" "$work/Case.kt" $'fun A() {\n    Column {\n        val a = 1\n        Title()\n    }\n}'

hook_case kotlin-style-check 0 "文字列とコメントの中の return は見ない" "$work/Case.kt" $'fun a(): String {\n    val b = "x ?: return"\n\n    // return\n    c()\n    return b\n}'
hook_case kotlin-style-check 0 "テンプレートの中の入れ子の文字列も、文字列として見ない" "$work/Case.kt" $'fun a(): String {\n    val b = "${c("{")}"\n    return b\n}'
hook_case kotlin-style-check 0 "文字の中の引用符で、文字列が始まったと見ない" "$work/Case.kt" $'fun a(): Char {\n    val b = \'"\'\n    return b\n}'
printf 'val a = 1\n\xff\xfe\n' >"$work/Broken.kt"
verify_case kotlin-style-check "$work/Broken.kt" 2 "NG フックが確かめられなかったので止める（kotlin-style-check: UnicodeDecodeError" "verify から呼ぶ時は、読めないファイルで落ちたら NG の行で止める"

finish
