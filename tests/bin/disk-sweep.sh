#!/bin/bash
set -uo pipefail

source "$(dirname "$0")/../support/assert.sh"
source "$root/tests/support/fixtures.sh"

script="$root/bin/disk-sweep.sh"
calls="$work/calls"
export HOME="$work/home"
export CC_UI_WORK_DIR="$work/snap"
derived_dir="$HOME/Library/Developer/Xcode/DerivedData"
xcode="$HOME/Library/Developer/Xcode"
devices="$HOME/Library/Developer/CoreSimulator/Devices"

fake_command xcrun "echo \"\$*\" >>\"$calls\"
[[ \"\$*\" == 'simctl list devices' ]] || exit 0
printf '== Devices ==\n-- iOS 27.0 --\n    iPhone A (BOOTED-UDID) (Booted)\n    iPhone B (STOPPED-UDID) (Shutdown)\n'"
fake_command launchctl "echo \"launchctl \$1\" >>\"$calls\""

derived_data() {
    mkdir -p "$derived_dir/$1"
    printf '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict><key>WorkspacePath</key><string>%s</string></dict></plist>\n' "$2" \
        >"$derived_dir/$1/info.plist"
}

snapshot_copy() {
    mkdir -p "$work/snap/$1"
    printf '%s\n' "$2" >"$work/snap/$1.origin"
}

setup() {
    rm -rf "$work/home" "$work/snap" "$work/repo" "$work/elsewhere"
    : >"$calls"
    mkdir -p "$HOME" "$work/repo/.claude/worktrees/live" "$work/repo/pkg/.build" "$work/elsewhere/live"
    git -C "$work/repo" init -q
    repo=$(cd "$work/repo" && pwd -P)
    other=$(cd "$work/elsewhere" && pwd -P)
    mkdir -p "$repo/.claude/worktrees/live/.build"

    derived_data gone "$work/gone/App.xcworkspace"
    derived_data main "$repo/pkg"
    derived_data other-live "$other/live"
    derived_data live "$repo/.claude/worktrees/live"
    derived_data snap "$work/snap/gone-abc/Package.swift"
    mkdir -p "$derived_dir/ModuleCache.noindex"

    snapshot_copy gone-abc "$work/gone"
    snapshot_copy live-jkl "$repo/.claude/worktrees/live"
    snapshot_copy other-mno "$other/live"
    snapshot_copy main-def "$repo/pkg"
    snapshot_copy busy-ghi "$work/busy"
    mkdir -p "$work/snap/busy-ghi.lock" "$work/snap/old-form-aaa" "$work/snap/old-busy-bbb" "$work/snap/old-busy-bbb.lock"
    snapshot_copy stale-pqr "$work/gone"
    mkdir -p "$work/snap/stale-pqr.lock"
    echo 999999 >"$work/snap/stale-pqr.lock/pid"

    mkdir -p "$devices/BOOTED-UDID/data/Library/Caches/com.apple.coresymbolicationd" \
        "$devices/STOPPED-UDID/data/Library/Caches/com.apple.coresymbolicationd"

    mkdir -p "$xcode/iOS DeviceSupport/iPhone18,3 27.1 (24B1)" "$xcode/iOS DeviceSupport/iPhone18,3 27.2.1 (24B156)" \
        "$xcode/iOS DeviceSupport/iPhone18,3 27.10 (24C1)" "$xcode/iOS DeviceSupport/iPhone17,1 26.0 (23A1)" \
        "$xcode/iOS DeviceSupport/27.0.1 (24A446)" "$xcode/iOS DeviceSupport/27.0.2 (24A500)"
    mkdir -p "$xcode/watchOS DeviceSupport/Watch7,1 11.0 (22R1)" "$xcode/watchOS DeviceSupport/Watch7,1 11.1 (22R2)"
}

setup
out=$(bash "$script" run 2>&1)
match "disk-sweep: 掃除の行を出す" "$out" "OK 掃除: DerivedData: 1 | 写し: 3 | シンボルのキャッシュ: 1 | DeviceSupport: 4 | .build: — | 使えないシミュレーター: 消した | 空き: * GB → * GB"
check "disk-sweep: 元の無い DerivedData を消す" test ! -d "$derived_dir/gone"
check "disk-sweep: 消した写しの DerivedData を消す" test ! -d "$derived_dir/snap"
check "disk-sweep: 元のある DerivedData は残す" test -d "$derived_dir/main"
check "disk-sweep: ほかのリポジトリの元のある DerivedData も残す" test -d "$derived_dir/other-live"
check "disk-sweep: 使っているワークツリーの DerivedData は残す" test -d "$derived_dir/live"
check "disk-sweep: info.plist の無いフォルダは残す" test -d "$derived_dir/ModuleCache.noindex"
check "disk-sweep: 元の無い写しを消す" test ! -d "$work/snap/gone-abc" -a ! -e "$work/snap/gone-abc.origin"
check "disk-sweep: 元のある写しは残す" test -d "$work/snap/live-jkl" -a -d "$work/snap/other-mno" -a -d "$work/snap/main-def"
check "disk-sweep: 止まった回のロックがある写しは取り直して消す" test ! -d "$work/snap/stale-pqr" -a ! -e "$work/snap/stale-pqr.lock"
check "disk-sweep: .origin の無い写しを消す" test ! -d "$work/snap/old-form-aaa"
check "disk-sweep: .lock のある写しは残す" test -d "$work/snap/busy-ghi"
check "disk-sweep: .origin の無い写しも .lock があれば残す" test -d "$work/snap/old-busy-bbb"
check "disk-sweep: 止まった機体のシンボルのキャッシュを消す" test ! -e "$devices/STOPPED-UDID/data/Library/Caches/com.apple.coresymbolicationd"
check "disk-sweep: 起動中の機体のシンボルのキャッシュは残す" test -d "$devices/BOOTED-UDID/data/Library/Caches/com.apple.coresymbolicationd"
check "disk-sweep: 機種ごとに最新の DeviceSupport だけを残す" test -d "$xcode/iOS DeviceSupport/iPhone18,3 27.10 (24C1)" -a ! -e "$xcode/iOS DeviceSupport/iPhone18,3 27.2.1 (24B156)" -a ! -e "$xcode/iOS DeviceSupport/iPhone18,3 27.1 (24B1)"
check "disk-sweep: 別の機種の DeviceSupport は残す" test -d "$xcode/iOS DeviceSupport/iPhone17,1 26.0 (23A1)"
check "disk-sweep: 機種の無い古い形は 1 つの機種として最新だけを残す" test -d "$xcode/iOS DeviceSupport/27.0.2 (24A500)" -a ! -e "$xcode/iOS DeviceSupport/27.0.1 (24A446)"
check "disk-sweep: watchOS の DeviceSupport も数える" test -d "$xcode/watchOS DeviceSupport/Watch7,1 11.1 (22R2)" -a ! -e "$xcode/watchOS DeviceSupport/Watch7,1 11.0 (22R1)"
check "disk-sweep: --repo が無ければ .build は消さない" test -d "$work/repo/pkg/.build"
check "disk-sweep: 使えないシミュレーターを消す" grep -qF "simctl delete unavailable" "$calls"

setup
out=$(CC_DISK_MIN_FREE_GB=0 bash "$script" run --repo "$work/repo" 2>&1)
match "disk-sweep: --repo で空きがあれば、掃除の行は .build の数と空きだけにする" "$out" "OK 掃除: .build: 1 | 空き: * GB → * GB"
check "disk-sweep: --repo で空きがあれば、元の無い DerivedData と写しは消さない" test -d "$derived_dir/gone" -a -d "$work/snap/gone-abc"
check "disk-sweep: --repo で空きがあれば、simctl を呼ばない" test ! -s "$calls"
check "disk-sweep: --repo でリポジトリの .build を消す" test ! -d "$work/repo/pkg/.build"
check "disk-sweep: .claude の下の .build は残す" test -d "$repo/.claude/worktrees/live/.build"
check "disk-sweep: 空きがあれば本体の DerivedData は残す" test -d "$derived_dir/main"
check "disk-sweep: 空きがあれば本体の写しは残す" test -d "$work/snap/main-def"

setup
out=$(CC_DISK_MIN_FREE_GB=999999999 bash "$script" run --repo "$work/repo" 2>&1)
match "disk-sweep: 空きが少なければ、本体の分も消すと出す" "$out" "OK 掃除（空きが少ないので本体の分も消した）: *"
check "disk-sweep: 空きが少なければ本体の DerivedData を消す" test ! -d "$derived_dir/main"
check "disk-sweep: 空きが少なければ本体の写しを消す" test ! -d "$work/snap/main-def"
check "disk-sweep: 空きが少なくても、使っているワークツリーの DerivedData は残す" test -d "$derived_dir/live"
check "disk-sweep: 空きが少なくても、使っているワークツリーの写しは残す" test -d "$work/snap/live-jkl"
check "disk-sweep: 空きが少なくても、ほかのリポジトリの元のある DerivedData は残す" test -d "$derived_dir/other-live"
check "disk-sweep: 空きが少なくても、ほかのリポジトリの元のある写しは残す" test -d "$work/snap/other-mno"
check "disk-sweep: 空きが少なくても、描いている途中の写しは残す" test -d "$work/snap/busy-ghi"

if [[ $(id -u) != 0 ]]; then
    setup
    derived_data stuck "$work/stuck/App.xcworkspace"
    mkdir -p "$derived_dir/stuck/Build/locked"
    touch "$derived_dir/stuck/Build/locked/file"
    chmod 555 "$derived_dir/stuck/Build/locked"
    out=$(bash "$script" run 2>&1)
    chmod 755 "$derived_dir/stuck/Build/locked"
    match "disk-sweep: 消せないものがあっても、最後まで進んで掃除の行を出す" "$out" "*OK 掃除: DerivedData: 1 | 写し: 3 |*"
    check "disk-sweep: 消せないものがあっても、ほかの元の無い DerivedData は消す" test ! -d "$derived_dir/gone"
fi

setup
out=$(CC_DISK_MIN_FREE_GB=999999999 bash "$script" run 2>&1)
check "disk-sweep: --repo が無ければ、空きが少なくても本体の分は消さない" test -d "$derived_dir/main" -a -d "$work/snap/main-def"

expect "NG 使い方" "disk-sweep: 引数が無ければ NG" bash "$script"
expect "NG 使い方" "disk-sweep: 知らない指示は NG" bash "$script" stop
expect "NG 使い方" "disk-sweep: 知らない引数は NG" bash "$script" run --all
expect "NG Git のリポジトリではない" "disk-sweep: リポジトリでない場所は NG" bash "$script" run --repo "$work/nothing"

fake_free() {
    fake_command df "printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/x 0 0 %s 0%% /\n' $(($1 * 1048576))"
}

setup
fake_free 20
out=$(CC_DISK_MIN_FREE_GB=20 bash "$script" run --repo "$work/repo" 2>&1)
match "disk-sweep: 空きが上限ちょうどなら、本体の分は消さない" "$out" "OK 掃除: *"
check "disk-sweep: 空きが上限ちょうどなら、本体の DerivedData は残す" test -d "$derived_dir/main"
setup
fake_free 19
out=$(CC_DISK_MIN_FREE_GB=20 bash "$script" run --repo "$work/repo" 2>&1)
match "disk-sweep: 空きが上限より 1 GB 少なければ、本体の分も消す" "$out" "OK 掃除（空きが少ないので本体の分も消した）: *"
setup
fake_free 19
out=$(CC_DISK_MIN_FREE_GB=abc bash "$script" run --repo "$work/repo" 2>&1)
match "disk-sweep: 数字でない上限は 20 に戻す（19 GB なら少ない）" "$out" "OK 掃除（空きが少ないので本体の分も消した）: *"
setup
fake_free 20
out=$(CC_DISK_MIN_FREE_GB=abc bash "$script" run --repo "$work/repo" 2>&1)
match "disk-sweep: 数字でない上限は 20 に戻す（20 GB なら足りる）" "$out" "OK 掃除: *"
rm -f "$work/bin/df"

setup
snapshot_copy vol-xyz "/Volumes/cc-no-such-volume/app"
derived_data vol "/Volumes/cc-no-such-volume/App.xcworkspace"
out=$(bash "$script" run 2>&1)
check "disk-sweep: 外れているボリュームの写しは、元が確かめられないので残す" test -d "$work/snap/vol-xyz"
check "disk-sweep: 外れているボリュームの DerivedData は残す" test -d "$derived_dir/vol"

setup
mkdir -p "$work/repo/node_modules/dep/.build" "$work/repo/Pods/dep/.build" "$work/repo/.git/dep/.build"
out=$(CC_DISK_MIN_FREE_GB=0 bash "$script" run --repo "$work/repo" 2>&1)
match "disk-sweep: .build の数に node_modules・Pods・.git の中を入れない" "$out" "OK 掃除: .build: 1 |*"
check "disk-sweep: node_modules の中の .build は残す" test -d "$work/repo/node_modules/dep/.build"
check "disk-sweep: Pods の中の .build は残す" test -d "$work/repo/Pods/dep/.build"
check "disk-sweep: .git の中の .build は残す" test -d "$work/repo/.git/dep/.build"

setup
fake_command xcrun "echo \"\$*\" >>\"$calls\"
[[ \"\$*\" == 'simctl delete unavailable' ]] && exit 1
[[ \"\$*\" == 'simctl list devices' ]] || exit 0
printf '== Devices ==\n'"
out=$(bash "$script" run 2>&1)
match "disk-sweep: simctl delete が失敗したら、消せなかったと出す" "$out" "OK 掃除: *| 使えないシミュレーター: 消せなかった |*"

setup
nox=$(minimal_path "$work/nox" awk basename cat cut df dirname find git grep kill mkdir plutil rm sort tail uname id tr head sed)
out=$(PATH="$nox" /bin/bash "$script" run 2>&1)
match "disk-sweep: xcrun が無ければ、確かめられなかったと出す" "$out" "OK 掃除: *| 使えないシミュレーター: 確かめられなかった |*"

setup
fake_command xcrun "echo \"\$*\" >>\"$calls\"
[[ \"\$*\" == 'simctl list devices' ]] && exit 1
exit 0"
out=$(bash "$script" run 2>&1)
match "disk-sweep: simctl list が失敗したら、シンボルのキャッシュは数えず消さない" "$out" "OK 掃除: *| シンボルのキャッシュ: 0 |*| 使えないシミュレーター: 消した |*"
check "disk-sweep: simctl list が失敗したら、止まった機体のシンボルのキャッシュも残す" test -d "$devices/STOPPED-UDID/data/Library/Caches/com.apple.coresymbolicationd"

setup
fake_command find "exit 1"
out=$(CC_DISK_MIN_FREE_GB=0 bash "$script" run --repo "$work/repo" 2>&1)
match "disk-sweep: find が失敗したら、.build は確かめられなかったと出す" "$out" "OK 掃除: .build: 確かめられなかった |*"
check "disk-sweep: find が失敗したら、.build は消さない" test -d "$work/repo/pkg/.build"
rm -f "$work/bin/find"

expect "NG 使い方" "disk-sweep: 値の無い --repo は NG" bash "$script" run --repo
expect "NG 使い方" "disk-sweep: install に余計な引数があれば NG" bash "$script" install extra

out=$(bash "$script" install 2>&1)
plist="$HOME/Library/LaunchAgents/com.claude-config.disk-sweep.plist"
match "disk-sweep: launchd の plist を入れる" "$out" "OK *を入れた"
check "disk-sweep: plist の形が正しい" plutil -lint "$plist"
match "disk-sweep: plist に月曜（1）を書く" "$(plutil -extract StartCalendarInterval.Weekday raw -o - "$plist")" "1"
match "disk-sweep: plist に 10 時を書く" "$(plutil -extract StartCalendarInterval.Hour raw -o - "$plist")" "10"
match "disk-sweep: plist に 0 分を書く" "$(plutil -extract StartCalendarInterval.Minute raw -o - "$plist")" "0"
check "disk-sweep: launchd に読み込ませる" grep -qx 'launchctl bootstrap' "$calls"

rm -f "$plist"
fake_command launchctl "[[ \$1 == bootstrap ]] || exit 0
echo 'Bootstrap failed: 5'
exit 5"
expect_status 5 "Bootstrap failed: 5" "disk-sweep: launchd への読み込みが失敗したら、その終了コードで止まる" bash "$script" install
out=$(bash "$script" install 2>&1)
refute "disk-sweep: 読み込みが失敗したら、入れたと出さない" grep -q '^OK' <<<"$out"

finish
