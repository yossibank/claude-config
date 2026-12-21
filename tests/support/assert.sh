root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fails=0

export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=commit.gpgsign GIT_CONFIG_VALUE_0=false
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
while IFS= read -r name; do unset "$name"; done < <(compgen -e | grep -E '^(CC|ASC)_' || true)
export LC_ALL=C TZ=UTC

ok() {
    echo "OK $1"
}

ng() {
    echo "NG $1"
    [[ $# -lt 2 ]] || printf '%s\n' "$2"
    fails=$((fails + 1))
}

check() {
    local label=$1
    shift
    if "$@" >/dev/null; then
        ok "$label"
    else
        ng "$label"
    fi
}

expect() {
    local want=$1 label=$2 out status
    shift 2
    out=$("$@" 2>&1)
    status=$?
    if [[ $want == OK && $status == 0 ]] || [[ $want != OK && $status != 0 && $out == *"$want"* ]]; then
        ok "$label"
    else
        ng "${label}（終了コード ${status}、期待は ${want}）" "$out"
    fi
}

refute() {
    local label=$1
    shift
    if "$@" >/dev/null 2>&1; then
        ng "$label"
    else
        ok "$label"
    fi
}

expect_status() {
    local code=$1 want=$2 label=$3 out status=0
    shift 3
    out=$("$@" 2>&1) || status=$?
    if [[ $status == "$code" && $out == *"$want"* ]]; then
        ok "$label"
    else
        ng "${label}（終了コード ${status}、期待は ${code} と「${want}」）" "$out"
    fi
}

match() {
    local label=$1 out=$2 pattern=$3
    if [[ $out == $pattern ]]; then
        ok "$label"
    else
        ng "$label" "$(printf '期待: %s\n実際:\n%s' "$pattern" "$out")"
    fi
}

replace_text() {
    local source=$1 dest=$2 old=$3 new=$4 text
    text=$(cat "$source"; echo x) || return 1
    text=${text%x}
    if [[ $text != *"$old"* ]]; then
        echo "置き換える語が無い: $old" >&2
        return 1
    fi
    printf '%s' "${text//"$old"/"$new"}" >"$dest"
}

PY_PRELUDE='import os
import sys
sys.path.insert(0, sys.argv[1] + "/lib")
from loader import load_hook, load_module'
export PY_PRELUDE

py_test() {
    python3 -I - "$root" "$@" 2>&1
}

make_apps() {
    local dir=$1 entry
    shift
    mkdir -p "$dir"
    for entry in "$@"; do
        mkdir -p "$dir/${entry%%=*}/store"
        echo "${entry#*=}" >"$dir/${entry%%=*}/store/app-id.txt"
    done
}

finish() {
    exit $((fails > 0))
}

offline() {
    export https_proxy=http://127.0.0.1:9 HTTPS_PROXY=http://127.0.0.1:9 http_proxy=http://127.0.0.1:9 HTTP_PROXY=http://127.0.0.1:9
    export NO_PROXY= no_proxy=
}
