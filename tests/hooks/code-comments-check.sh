#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"
source "$(dirname "$0")/../support/hook_fixtures.sh"
stop="コメントがある（rules/code-comments.md）"

hook_case code-comments-check 2 "Swift の行のコメントで止める" "$work/a/A.swift" $'let a = 1\n// 説明\nlet b = 2' "$stop"
hook_case code-comments-check 2 "Swift の説明のコメントで止める" "$work/a/B.swift" $'/// 説明\nstruct B {}' "$stop"
hook_case code-comments-check 2 "Swift の行の後ろのコメントで止める" "$work/a/C.swift" 'let a = 1 // 説明' "$stop"
hook_case code-comments-check 2 "Swift の囲みのコメントで止める" "$work/a/D.swift" $'/* 説明 */\nlet a = 1' "$stop"
hook_case code-comments-check 0 "Swift の文字列の中の // は通す" "$work/a/E.swift" 'let url = "https://example.com/a"'
hook_case code-comments-check 0 "Swift の複数行の文字列の中は通す" "$work/a/F.swift" $'let text = """\n// 中身\n"""'
hook_case code-comments-check 0 "Package.swift の swift-tools-version は通す" "$work/a/Package.swift" $'// swift-tools-version: 6.0\nimport PackageDescription'
hook_case code-comments-check 2 "1 行目でない swift-tools-version は止める" "$work/a/G.swift" $'import Foundation\n// swift-tools-version: 6.0' "$stop"
hook_case code-comments-check 0 "swiftlint への指定は通す" "$work/a/H.swift" $'// swiftlint:disable:next force_unwrapping\nlet a = b!'
hook_case code-comments-check 0 "swiftformat への指定は通す" "$work/a/I.swift" $'// swiftformat:disable all\nlet a = 1'

hook_case code-comments-check 2 "Kotlin の行のコメントで止める" "$work/a/A.kt" $'val a = 1\n// 説明' "$stop"
hook_case code-comments-check 2 "Kotlin の囲みのコメントで止める" "$work/a/B.kt" $'/** 説明 */\nclass B' "$stop"
hook_case code-comments-check 2 "Gradle の Kotlin のコメントで止める" "$work/a/build.gradle.kts" $'// 説明\nplugins {}' "$stop"
hook_case code-comments-check 0 "Kotlin の文字列の中の // は通す" "$work/a/C.kt" 'val url = "https://example.com"'
hook_case code-comments-check 0 "Kotlin の文字列の式の中の // と /* は、コメントと見ない" "$work/a/E.kt" $'val a = "${b // c}"\nval d = "${e /* f */}"'
hook_case code-comments-check 0 "ktlint への指定は通す" "$work/a/D.kt" $'// ktlint-disable no-wildcard-imports\nimport a.*'

hook_case code-comments-check 2 "シェルの行のコメントで止める" "$work/a/a.sh" $'#!/bin/bash\n# 説明\necho a' "$stop"
hook_case code-comments-check 2 "シェルの行の後ろのコメントで止める" "$work/a/b.sh" $'#!/bin/bash\necho a # 説明' "$stop"
hook_case code-comments-check 0 "シェバンは通す" "$work/a/c.sh" $'#!/bin/bash\necho a'
hook_case code-comments-check 0 "シェルの引数の数と配列の長さは通す" "$work/a/d.sh" $'#!/bin/bash\n[[ $# -ge 1 ]] && echo "${#items[@]}"'
hook_case code-comments-check 0 "シェルの引用と語の中の # は通す" "$work/a/e.sh" $'#!/bin/bash\necho "# a" \'# b\' c#d'
hook_case code-comments-check 0 "ヒアドキュメントの中の # は通す" "$work/a/f.sh" $'#!/bin/bash\ncat <<EOF\n# 見出し\nEOF'
hook_case code-comments-check 0 "複数行の引用の中の # は通す" "$work/a/g.sh" $'#!/bin/bash\necho \'a\n# b\''
hook_case code-comments-check 2 "\$'…' の中の \\' の後も読み続ける" "$work/a/i.sh" "#!/bin/bash"$'\n'"a=\$'x\\'y'"$'\necho a <<EOF\nEOF\n# 説明' "$stop"
hook_case code-comments-check 0 "shellcheck への指定は通す" "$work/a/h.sh" $'#!/bin/bash\n# shellcheck disable=SC2086\necho $a'

hook_case code-comments-check 2 "Makefile のコメントで止める" "$work/a/Makefile" $'# 説明\nverify:\n\techo ok' "$stop"
hook_case code-comments-check 2 "YAML のコメントで止める" "$work/a/a.yml" $'on: push\n# 説明\njobs: {}' "$stop"
hook_case code-comments-check 2 "TOML のコメントで止める" "$work/a/a.toml" $'# 説明\n[versions]' "$stop"
hook_case code-comments-check 2 "YAML の語の中の ' を引用とみなさない" "$work/a/c.yml" $'name: Don\'t stop\n# 説明' "$stop"
hook_case code-comments-check 0 "YAML の値の中の # は通す" "$work/a/b.yaml" 'run: echo "a#b" c#d'
hook_case code-comments-check 0 "対象でない拡張子は見ない" "$work/a/a.md" $'# 見出し\n\n本文。'

printf 'let a = 1 // 説明\n' >"$work/verify.swift"
verify_case code-comments-check "$work/verify.swift" 2 "NG $work/verify.swift:1: コメントを消す" "verify から呼ぶ時は NG の行で止める"

finish
