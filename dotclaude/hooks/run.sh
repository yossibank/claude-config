#!/bin/bash
set -uo pipefail

here=$(dirname "$0")
missing() {
    echo "NG フックが無い: ${here}/${1:-}.py。claude-config を ~/Applications/AI/claude-config に置き、config-install.sh を走らせ直す" >&2
}
all=0
[[ ${1:-} == --all ]] && all=1
if [[ $all -eq 0 ]]; then
    [[ $# -ge 1 && -f "${here}/${1}.py" ]] || { missing "${1:-}"; exit 1; }
fi
off=$(printf '%s' "${CC_HOOKS_OFF:-}" | tr -s '[:space:],' ' ')
export CC_HOOKS_OFF=$off
read -ra names <<<"$off"
unknown=()
for name in ${names[@]+"${names[@]}"}; do
    [[ -f "${here}/${name}.py" ]] || unknown+=("$name")
done
[[ ${#unknown[@]} -eq 0 ]] || echo "CC_HOOKS_OFF に hooks/ に無い名前がある: ${unknown[*]}" >&2
is_off() {
    local name
    for name in ${names[@]+"${names[@]}"}; do
        [[ $name == "$1" ]] && return 0
    done
    return 1
}
if [[ $all -eq 1 ]]; then
    shift
    [[ $# -ge 1 ]] || { echo "NG --all にはフックの名前が要る" >&2; exit 1; }
    input=$(cat)
    worst=0
    for name in "$@"; do
        if [[ ! -f "${here}/${name}.py" ]]; then
            missing "$name"
            worst=1
            continue
        fi
        is_off "$name" && continue
        code=0
        printf '%s' "$input" | python3 -I "${here}/${name}.py" || code=$?
        [[ $code -le $worst ]] || worst=$code
    done
    exit "$worst"
fi
is_off "$1" && exit 0
hook="${here}/${1}.py"
shift
exec python3 -I "$hook" "$@"
