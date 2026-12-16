#!/bin/bash
# Run only under the package and display locks on the clipboard lab.
set -euo pipefail
cd /root/e2e/RV3M484
source_vm=rv3m484-a
dest_vm=rv3m484-b
template=rv3m484-tpl
lab=/root/e2e/L2
store=/run/qubes/qubes-clipboard.bin
packages=(qubes-gui-daemon qubes-gui-dom0 qubes-gui-daemon-selinux qubes-audio-daemon qubes-audio-dom0 qubes-manager)
stock=()
for pkg in "${packages[@]}"; do
    stock+=("$lab/stock/$(rpm -q "$pkg").rpm")
done
note() { echo "$(date -u +%FT%TZ) RESUBMIT-V3-manager $*" | tee -a /root/e2e/SWAP.log; }
x() { runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 timeout "${xwait:-12}" xdotool "$@"; }
shot() { bash "$lab/shot.sh" "$PWD/shots/$1.png"; }
install_set() {
    note "install $*"
    rpm -U --oldpackage --replacepkgs "$@"
    for file; do
        p=$(rpm -qp --qf '%{NAME}' "$file")
        test "$(rpm -q --qf '%{SHA256HEADER}' "$p")" = "$(rpm -qp --qf '%{SHA256HEADER}' "$file")"
        rpm -q "$p"
    done
}
boot=$(head -1 /proc/sys/kernel/random/boot_id)
test "$boot" = 2b9452b8-8c8e-474c-81a2-e988c10e27da
hostname
head -1 /etc/qubes-release
uname -r
xl info | awk '/free_memory|xen_version/'
echo "KSM=$(head -1 /sys/kernel/mm/ksm/run) boot_id=$boot"
for f in "${stock[@]}"; do
    test -s "$f"
    test "$(rpm -qp --qf '%{SHA256HEADER}' "$f")" = "$(rpm -q --qf '%{SHA256HEADER}' "$(rpm -qp --qf '%{NAME}' "$f")")"
done
rpm -V "${packages[@]}"
for v in "$source_vm" "$dest_vm" "$template"; do
    if qvm-check -q "$v"; then echo "already exists $v"; exit 1; fi
done
mkdir -p shots
logs=$(mktemp -d /var/tmp/rv3m484.XXXXXXXX)
chmod 755 "$logs"
created=()
swapped=no
viewer=
cleanup() {
    local rc=$? dirty=0 v
    trap - EXIT
    set +e
    if [[ -n $viewer ]]; then systemctl stop "$viewer"; fi
    for ((i=${#created[@]}-1; i>=0; --i)); do
        v=${created[i]}
        if qvm-check -q --running "$v"; then qvm-shutdown --wait "$v" || dirty=1; fi
        qvm-remove --force "$v" || dirty=1
        if qvm-check -q "$v"; then dirty=1; else echo "Removed $v"; fi
    done
    if [[ $swapped == yes ]]; then install_set "${stock[@]}" || dirty=1; fi
    rpm -V "${packages[@]}" || dirty=1
    for f in "${stock[@]}"; do
        test "$(rpm -qp --qf '%{SHA256HEADER}' "$f")" = "$(rpm -q --qf '%{SHA256HEADER}' "$(rpm -qp --qf '%{NAME}' "$f")")" || dirty=1
    done
    rm -f "$logs"/{log,65000,256000,300000}.txt
    rmdir "$logs"
    if ((dirty)); then note "RESTORE ERROR, inspect live.log"; exit 2; fi
    note "END stock RPM headers match, rpm -V clean, throwaway qubes removed, test exit=$rc"
    exit "$rc"
}
trap cleanup EXIT
note "START boot_id=$boot; temporary qubes $source_vm $dest_vm $template"
seq 1 30 | awk '{print "l2e log line "$1}' > "$logs/log.txt"
for n in 65000 256000 300000; do head -c "$n" /dev/zero | tr '\0' 'x' > "$logs/$n.txt"; done
chmod 644 "$logs"/*.txt
new_app() {
    qvm-create -q --class AppVM --template "$2" --label "$3" --property netvm="" "$1"
    created+=("$1")
}
start_app() {
    qvm-start -q "$1"
    qvm-run -p "$1" 'cat > /home/user/clip484.py; rpm -q qubes-gui-agent' < "$lab/l2e_clip.py"
}
key() {
    local win w
    if ! win=$(xwait=40 x search --onlyvisible --sync --name "$1" | tail -1); then
        echo "No visible window matches $1; windows named L2E, Warning or log:"
        for w in $(x search --name 'L2E|Warning|log' || true); do x getwindowname "$w" || true; done
        return 1
    fi
    echo "Focus $(x getwindowname "$win") ($(runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority timeout 5 xprop -id "$win" _QUBES_VMNAME 2>/dev/null)): ${*:2}"
    x windowactivate --sync "$win"
    test "$(x getactivewindow)" = "$win"
    x key --clearmodifiers --delay 160 "${@:2}"
}
# The helpers run in the foreground for 300 s, so start them in the background
# and wait for their first line (a fresh qube's first GTK start can take a
# while), and for the old window to go before the next one is used.
helper() {
    local vm=$1 log=$2
    shift 2
    qvm-run -q "$vm" "(python3 /home/user/clip484.py $* > $log 2>&1 &)"
    if ! timeout 90 bash -c 'until qvm-run -q -p "$1" "test -s $2"; do sleep .5; done' _ "$vm" "$log"; then
        echo "Helper in $vm printed nothing in 90 s:"
        qvm-run -p "$vm" "cat $log; pgrep -af clip484" || true
        return 1
    fi
    qvm-run -p "$vm" "head -3 $log"
}
gone() {
    local n
    for n in $(seq 60); do
        x search --onlyvisible --name "$1" > /dev/null || return 0
        sleep .2
    done
    return 1
}
stop_helper() {
    qvm-run -p "$1" "pkill -f '^python3 /home/user/clip484.py $2' || true"
    gone "L2E-$3"
}
meta() {
    echo "bytes $(stat -c %s "$store") source $(head -c 40 "$store.source")"
    if [[ -f $store.image ]]; then stat -c 'image size %s' "$store.image"; fi
    stat -c '%n %U:%G %a' "$store"*
    tr '\n' ' ' < "$store.metadata"
    echo
}
viewer_copy() {
    local label=$1 file=$2
    viewer=rv3m484-viewer-$label
    systemd-run --quiet --collect --unit="$viewer" --uid=user --setenv=DISPLAY=:0 \
        --setenv=XAUTHORITY=/run/lightdm/user/xauthority --setenv=XDG_RUNTIME_DIR=/run/user/1000 \
        /usr/bin/timeout 120 /usr/bin/qubes-log-viewer "$logs/$file.txt"
    key "$logs/$file.txt" Tab space
    if [[ $file == 300000 ]]; then
        x search --onlyvisible --sync --name 'Warning!' > /dev/null
        shot "$label-copy"
        meta
        key 'Warning!' Return
    else
        timeout 12 bash -c 'until cmp -s "$1" "$2" && test "$(head -c 40 "$2.source")" = dom0; do sleep .2; done' _ "$logs/$file.txt" "$store"
        x search --onlyvisible --sync --class notifyd > /dev/null || true
        shot "$label-copy"
        meta
        cmp "$logs/$file.txt" "$store"
        test "$(head -c 40 "$store.source")" = dom0
    fi
    systemctl stop "$viewer"
    viewer=
}
guest_copy() {
    helper "$source_vm" /tmp/src.log "$@"
    key "L2E-SRC" ctrl+shift+c
    timeout 12 bash -c 'until grep -qF "\"vmname\":\"$2\"" "$1.metadata" && test "$(head -c 40 "$1.source")" = "$2"; do sleep .2; done' _ "$store" "$source_vm"
    meta
}
paste() {
    local label=$1 expect=$2
    helper "$dest_vm" "/tmp/$label.log" dst
    key "L2E-DST" ctrl+shift+v
    timeout 15 bash -c 'until qvm-run -p "$1" "tail -1 /tmp/$2.log" | grep -qF -- "$3"; do sleep .5; done' _ "$dest_vm" "$label" "$expect" || true
    shot "$label-paste"
    qvm-run -p "$dest_vm" "head -10 /tmp/$label.log" | tee "$label.received"
    stop_helper "$dest_vm" dst DST
    awk -v expected="$expect" 'END {exit !index($0, expected)}' "$label.received"
}
draft() {
    install_set "$PWD"/qubes-manager-4.3.25-1.0.rv3m484.fc41.noarch.rpm
    sha256sum /usr/lib/python3.13/site-packages/qubesmanager/clipboard.py
}
new_app "$dest_vm" fedora-44-xfce blue
start_app "$dest_vm"
swapped=yes
draft
echo "Stock GUI text paste"
rm -f "$store.metadata"
echo "Removed $store.metadata, so the Log Viewer copy creates it"
viewer_copy text43 log
paste text43 'l2e log line 1'
qvm-shutdown --wait "$dest_vm"
install_set "${stock[5]}"
qvm-clone -q fedora-44-xfce "$template"
created=("$template" "$dest_vm")
qvm-prefs "$template" netvm ""
qvm-start -q "$template"
for pkg in qubes-gui-agent qubes-gui-agent-xfce pipewire-qubes; do
    qvm-run -p -u root "$template" "cat > /tmp/$pkg.rpm" < "$lab/rpms/gamain/$pkg-4.4.2-1.gamain.fc44.x86_64.rpm"
done
qvm-run -p -u root "$template" 'rpm -U /tmp/qubes-gui-agent.rpm /tmp/qubes-gui-agent-xfce.rpm /tmp/pipewire-qubes.rpm && rpm -q qubes-gui-agent'
qvm-shutdown --wait "$template"
qvm-prefs "$dest_vm" template "$template"
new_app "$source_vm" "$template" orange
install_set "$lab"/rpms/gdmain/*.rpm
start_app "$source_vm"
start_app "$dest_vm"
for phase in stock patched reverted; do
    echo "Phase: $phase"
    case $phase in
        patched) draft ;;
        reverted) install_set "${stock[5]}" ;;
    esac
    rpm -q qubes-manager
    guest_copy src 400 300
    test "$(stat -c %s "$store.image")" = 480000
    viewer_copy "$phase" log
    if [[ $phase == patched ]]; then
        test "$(stat -c %s "$store.image")" = 0
        paste "$phase" 'l2e log line 1'
        stop_helper "$source_vm" 'src ' SRC
        guest_copy srct rv3m484-normal
        paste qube-text rv3m484-normal
        viewer_copy accepted65 65000
        viewer_copy accepted256 256000
        before=$(sha256sum "$store" "$store.source" "$store.metadata" "$store.image")
        viewer_copy refused 300000
        test "$before" = "$(sha256sum "$store" "$store.source" "$store.metadata" "$store.image")"
        echo "300000 bytes refused; clipboard files unchanged"
    else
        paste "$phase" 'IMAGE 400x300'
    fi
    stop_helper "$source_vm" src SRC
done
