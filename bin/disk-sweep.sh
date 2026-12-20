#!/bin/bash
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
source "$here/../lib/git.sh"

label=com.claude-config.disk-sweep
xcode="$HOME/Library/Developer/Xcode"

usage() {
    echo "NG 使い方: disk-sweep.sh run [--repo <リポジトリ>] | install"
    exit 1
}

in_main() {
    [[ $low == 1 ]] || return 1
    case $1 in
        "$repo/.claude" | "$repo/.claude"/*) return 1 ;;
        "$repo" | "$repo"/*) return 0 ;;
    esac
    return 1
}

expired() {
    [[ ! -e $1 ]] || in_main "$1"
}

mounted() {
    local volume
    case $1 in
        /Volumes/*)
            volume=${1#/Volumes/}
            [[ -d /Volumes/${volume%%/*} ]]
            return
            ;;
    esac
    return 0
}

free_gb() {
    df -Pk "$HOME" | awk 'NR == 2 { print int($4 / 1048576) }'
}

derived_plists() {
    local plist path

    for plist in "$xcode"/DerivedData/*/info.plist; do
        path=$(plutil -extract WorkspacePath raw "$plist" 2>/dev/null) || continue
        printf '%s\t%s\n' "$path" "$(dirname "$plist")"
    done
}

remove_copy() {
    local path dir

    while IFS=$'\t' read -r path dir; do
        [[ $path == "$1"/* ]] || continue
        rm -rf "$dir" || true
    done < <(derived_plists)

    rm -rf "$1" "$1.origin"
}

lock_copy() {
    local holder
    if ! mkdir "$1.lock" 2>/dev/null; then
        holder=$(cat "$1.lock/pid" 2>/dev/null || true)
        if [[ -n $holder ]] && ! kill -0 "$holder" 2>/dev/null; then
            rm -rf "$1.lock"
        fi
        mkdir "$1.lock" 2>/dev/null || return 1
    fi
    echo $$ >"$1.lock/pid"
}

sweep_snapshots() {
    local origin_file copy origin
    copies=0

    for origin_file in "$snapshots"/*.origin; do
        [[ -f $origin_file ]] || continue
        copy=${origin_file%.origin}
        origin=$(<"$origin_file")
        mounted "$origin" && expired "$origin" && lock_copy "$copy" || continue
        remove_copy "$copy" && copies=$((copies + 1))
        rm -rf "$copy.lock" || true
    done

    for copy in "$snapshots"/*; do
        [[ -d $copy ]] || continue
        case $copy in *.lock) continue ;; esac
        [[ ! -e $copy.origin ]] || continue
        lock_copy "$copy" || continue
        remove_copy "$copy" && copies=$((copies + 1))
        rm -rf "$copy.lock" || true
    done
}

sweep_derived_data() {
    local path dir
    derived=0

    while IFS=$'\t' read -r path dir; do
        mounted "$path" && expired "$path" || continue
        rm -rf "$dir" || continue
        derived=$((derived + 1))
    done < <(derived_plists)
}

sweep_package_builds() {
    local list build
    builds=0

    list=$(find "$repo" \( -name .git -o -name node_modules -o -name Pods -o -path "$repo/.claude" \) -prune \
        -o -type d -name .build -prune -print) || { builds="確かめられなかった"; return; }

    while IFS= read -r build; do
        [[ -n $build ]] || continue
        rm -rf "$build" || continue
        builds=$((builds + 1))
    done <<<"$list"
}

sweep_simulators() {
    local list dir cache udid
    symbols=0

    command -v xcrun >/dev/null || { simulators="確かめられなかった"; return; }

    if list=$(xcrun simctl list devices 2>/dev/null); then
        for dir in "$HOME"/Library/Developer/CoreSimulator/Devices/*/; do
            cache="${dir}data/Library/Caches/com.apple.coresymbolicationd"
            [[ -e $cache ]] || continue
            udid=$(basename "$dir")
            [[ $(grep -F "$udid" <<<"$list" || true) != *"(Booted)"* ]] || continue
            rm -rf "$cache" || continue
            symbols=$((symbols + 1))
        done
    fi

    xcrun simctl delete unavailable >/dev/null 2>&1 && simulators="消した" || simulators="消せなかった"
}

sweep_device_support() {
    local root dir name model version newest entries
    support=0

    for root in "$xcode"/*DeviceSupport; do
        [[ -d $root ]] || continue
        entries=""
        for dir in "$root"/*/; do
            [[ -d $dir ]] || continue
            name=$(basename "$dir")
            case $name in
                [0-9]*) model=legacy version=${name%% *} ;;
                *)
                    model=${name%% *}
                    version=${name#* }
                    version=${version%% *}
                    ;;
            esac
            entries+="$model"$'\t'"$version"$'\t'"$name"$'\n'
        done
        [[ -n $entries ]] || continue

        while IFS= read -r model; do
            newest=$(awk -F'\t' -v m="$model" '$1 == m { print $2 }' <<<"$entries" | sort -V | tail -n 1)
            while IFS=$'\t' read -r _ version name; do
                [[ $version != "$newest" ]] || continue
                rm -rf "${root:?}/$name" || continue
                support=$((support + 1))
            done < <(awk -F'\t' -v m="$model" '$1 == m' <<<"$entries")
        done < <(cut -f1 <<<"$entries" | sort -u)
    done
}

run_sweep() {
    local min_free before scope
    repo=""

    while [[ $# -gt 0 ]]; do
        case $1 in
            --repo)
                [[ $# -ge 2 ]] || usage
                repo=$(resolve_repo "$2") || {
                    echo "$repo"
                    exit 1
                }
                shift 2
                ;;
            *) usage ;;
        esac
    done

    snapshots=${CC_UI_WORK_DIR:-$HOME/Library/Caches/ui-snapshot}
    before=$(free_gb)
    min_free=${CC_DISK_MIN_FREE_GB:-20}
    [[ $min_free =~ ^[0-9]+$ ]] || min_free=20
    low=0
    [[ -n $repo && -n $before ]] && ((before < min_free)) && low=1

    if [[ -n $repo && $low == 0 ]]; then
        sweep_package_builds
        echo "OK 掃除: .build: $builds | 空き: ${before:-?} GB → $(free_gb) GB"
        return
    fi

    sweep_snapshots
    sweep_derived_data
    sweep_simulators
    sweep_device_support
    builds="—"
    [[ -z $repo ]] || sweep_package_builds

    scope="掃除"
    [[ $low == 1 ]] && scope="掃除（空きが少ないので本体の分も消した）"
    echo "OK $scope: DerivedData: $derived | 写し: $copies | シンボルのキャッシュ: $symbols | DeviceSupport: $support | .build: $builds | 使えないシミュレーター: $simulators | 空き: ${before:-?} GB → $(free_gb) GB"
}

install_agent() {
    local plist="$HOME/Library/LaunchAgents/$label.plist"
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
        <string>$here/disk-sweep.sh</string>
        <string>run</string>
    </array>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>$PATH</string>
    </dict>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Weekday</key>
        <integer>1</integer>
        <key>Hour</key>
        <integer>10</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
    <key>StandardOutPath</key>
    <string>$HOME/Library/Logs/disk-sweep.log</string>
    <key>StandardErrorPath</key>
    <string>$HOME/Library/Logs/disk-sweep.log</string>
</dict>
</plist>
PLIST
    launchctl bootout "gui/$(id -u)/$label" >/dev/null 2>&1 || true
    launchctl bootstrap "gui/$(id -u)" "$plist"
    echo "OK $plist を入れた"
}

[[ $# -ge 1 ]] || usage
mode=$1
shift
case $mode in
    run) run_sweep "$@" ;;
    install) [[ $# -eq 0 ]] || usage; install_agent ;;
    *) usage ;;
esac
