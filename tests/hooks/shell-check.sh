#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$(dirname "$0")/../support/fixtures.sh"
source "$(dirname "$0")/../support/hook_fixtures.sh"
stop="シェルスクリプトに直すところがある"

printf '#!/bin/bash\necho "x $name%s"\n' '。' >"$work/wide.sh"
printf '#!/bin/bash\necho "x ${name}。"\n' >"$work/ok.sh"
run shell-check 2 "shell: 変数の直後の全角で止まる" "$(file_call "$work/wide.sh")" "$stop"
run shell-check 0 "shell: \${名前} で囲めば通る" "$(file_call "$work/ok.sh")"
printf '#!/bin/bash\nif true; then\n' >"$work/broken.sh"
run shell-check 2 "shell: bash -n が通らなければ止まる" "$(file_call "$work/broken.sh")" "$stop"

cp "$work/wide.sh" "$work/wide.txt"
run shell-check 0 "shell: 対象外の拡張子は見ない" "$(file_call "$work/wide.txt")"
run shell-check 0 "shell: 無いファイルは通す" "$(file_call "$work/none.sh")"

printf '#!/bin/bash\n# %s%s\necho ok\n' '$HOME' '用の説明' >"$work/comment.sh"
run shell-check 0 "shell: 注釈の行の変数の直後の全角は指摘しない" "$(file_call "$work/comment.sh")"
out=$(py_test "$work/ok.sh" <<'EOF'
import os
exec(os.environ["PY_PRELUDE"])
import subprocess
hook = load_hook("shell-check")


def slow(*args, **kwargs):
    raise subprocess.TimeoutExpired(args[0], 10)


hook.subprocess.run = slow
print(hook.check(sys.argv[2]))
EOF
)
match "shell: bash -n が時間切れなら、指摘として返す" "$out" "*bash -n を走らせられなかった（TimeoutExpired）*"

verify_case shell-check "$work/broken.sh" 2 "$work/broken.sh:" "verify から呼ぶ時は NG の行で止める" min

finish
