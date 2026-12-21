export TMPDIR="$work/state/"
export HOME="$work/home"
mkdir -p "$TMPDIR" "$HOME"
hooks="$root/dotclaude/hooks/run.sh"
run_check="$root/dotclaude/skills/pr-create/scripts/run-check.sh"
rules="$root/dotclaude/rules"

app="$work/app"
mkdir -p "$app/ios/Features" "$app/docs"
echo 'struct A {}' >"$app/ios/Features/HomeView.swift"
echo '# 概要' >"$app/docs/overview.md"
echo '{}' >"$app/data.json"
git -C "$app" init -q
commit "$app" init
swift="$app/ios/Features/HomeView.swift"

gate_failed="フックが確かめられなかったので止める"

run() {
    local hook=$1 expect=$2 label=$3 payload=$4 want=${5:-} out status
    shift $(($# < 5 ? $# : 5))
    out=$(echo "$payload" | bash "$hooks" "$hook" "$@" 2>&1)
    status=$?
    if [[ $status != "$expect" ]]; then
        ng "${label}（終了コード ${status}、期待は ${expect}）" "$out"
    elif [[ $expect == 2 && -z $want ]]; then
        ng "${label}（止める case には、期待する文が要る）" "$out"
    elif [[ $expect == 2 && $out == *"$gate_failed"* && $want != *"$gate_failed"* ]]; then
        ng "${label}（フックが例外で落ちた）" "$out"
    elif [[ $out != *"$want"* ]]; then
        ng "${label}（出力に「${want}」が無い）" "$out"
    else
        ok "$label"
    fi
}

hook_case() {
    local hook=$1 expect=$2 label=$3 path=$4 text=$5 want=${6:-}
    mkdir -p "$(dirname "$path")"
    printf '%s\n' "$text" >"$path"
    run "$hook" "$expect" "$hook: $label" "$(file_call "$path")" "$want"
}

verify_case() {
    local hook=$1 file=$2 want_status=$3 pattern=$4 label=${5:-"verify から呼ぶ時は、終了コード $3 で「$4」を出す"} times=${6:-1} out status line count=0
    out=$(bash "$hooks" "$hook" "$file" </dev/null 2>&1)
    status=$?
    while IFS= read -r line; do
        [[ $line == "NG "*"$pattern"* ]] && count=$((count + 1))
    done <<<"$out"
    if [[ $status == "$want_status" && ( $times == min && $count -ge 1 || $times == 1 && $count == 1 ) ]]; then
        ok "$hook: $label"
    else
        ng "$hook: ${label}（終了コード ${status}、期待は ${want_status} と「${pattern}」）" "$out"
    fi
}

edit() {
    jq -cn --arg session "$1" --arg agent "$2" --arg transcript "$3" --arg path "$4" \
        '{session_id: $session, agent_id: $agent, tool_name: "Edit", transcript_path: $transcript, tool_input: {file_path: $path}}'
}

read_rule() {
    jq -cn --arg session "$1" --arg agent "$2" --arg path "$rules/$3" \
        '{session_id: $session, agent_id: $agent, tool_name: "Read", tool_input: {file_path: $path}}' | bash "$hooks" rules-require-read
}

nth() {
    sed -n "${1}p" <<<"$2"
}

file_call() {
    jq -cn --arg path "$1" '{tool_input: {file_path: $path}}'
}

bash_call() {
    jq -cn --arg id "$1" --arg cwd "$app" --arg command "$2" \
        '{session_id: "b", tool_use_id: $id, cwd: $cwd, tool_input: {command: $command}}'
}
