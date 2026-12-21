take_lock() {
    local holder
    if ! mkdir "$1" 2>/dev/null; then
        holder=$(cat "$1/pid" 2>/dev/null || true)
        if [[ -n $holder ]] && ! kill -0 "$holder" 2>/dev/null; then
            rm -rf "$1"
        fi
        mkdir "$1" 2>/dev/null || return 1
    fi
    echo $$ >"$1/pid"
}

install_launch_agent() {
    local label=$1 script=$2 log=$3 schedule=$4 plist args="" arg
    shift 4
    plist="$HOME/Library/LaunchAgents/$label.plist"
    for arg in "$@"; do
        args+="        <string>$arg</string>
"
    done
    mkdir -p "$(dirname "$plist")" "$HOME/Library/Logs"
    cat >"$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$label</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$script</string>
$args    </array>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>$PATH</string>
    </dict>
$schedule
    <key>StandardOutPath</key>
    <string>$HOME/Library/Logs/$log</string>
    <key>StandardErrorPath</key>
    <string>$HOME/Library/Logs/$log</string>
</dict>
</plist>
PLIST
    launchctl bootout "gui/$(id -u)/$label" >/dev/null 2>&1 || true
    launchctl bootstrap "gui/$(id -u)" "$plist"
    echo "OK $plist を入れた"
}
