#!/bin/bash
# Run only under the package and display locks on the clipboard lab.
set -euo pipefail
cd /root/e2e/RCM484
source_vm=rcm484-a
dest_vm=rcm484-b
template=rcm484-tpl
lab=/root/e2e/L2
store=/run/qubes/qubes-clipboard.bin
packages=(qubes-gui-daemon qubes-gui-dom0 qubes-gui-daemon-selinux qubes-audio-daemon qubes-audio-dom0 qubes-manager)
stock=()
for pkg in "${packages[@]}"; do
    stock+=("$lab/stock/$(rpm -q "$pkg").rpm")
done
note() { echo "$(date -u +%FT%TZ) RESUBMIT-CODE-manager $*" | tee -a /root/e2e/SWAP.log; }
x() { runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 timeout 12 xdotool "$@"; }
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
logs=$(mktemp -d /var/tmp/rcm484.XXXXXXXX)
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
    local win
    win=$(x search --onlyvisible --sync --name "$1" | tail -1)
    echo "Focus $(x getwindowname "$win"): ${*:2}"
    x windowactivate --sync "$win"
    test "$(x getactivewindow)" = "$win"
    x key --clearmodifiers --delay 160 "${@:2}"
}
meta() {
    echo "bytes $(stat -c %s "$store") source $(head -c 40 "$store.source")"
    if [[ -f $store.image ]]; then stat -c 'image size %s' "$store.image"; fi
    tr '\n' ' ' < "$store.metadata"
    echo
}
viewer_copy() {
    local label=$1 file=$2
    viewer=rcm484-viewer-$label
    systemd-run --quiet --collect --unit="$viewer" --uid=user --setenv=DISPLAY=:0 \
        --setenv=XAUTHORITY=/run/lightdm/user/xauthority --setenv=XDG_RUNTIME_DIR=/run/user/1000 \
        /usr/bin/timeout 120 /usr/bin/qubes-log-viewer "$logs/$file.txt"
    key "$logs/$file.txt" Tab space
    shot "$label-copy"
    meta
    if [[ $file == 300000 ]]; then
        key 'Warning!' Return
    else
        cmp "$logs/$file.txt" "$store"
        test "$(head -c 40 "$store.source")" = dom0
    fi
    systemctl stop "$viewer"
    viewer=
}
guest_copy() {
    qvm-run -q "$source_vm" "exec python3 /home/user/clip484.py $*"
    key "$source_vm.*L2E-SRC" ctrl+shift+c
    timeout 12 bash -c 'until test "$(head -c 40 "$1.source")" = "$2"; do sleep .2; done' _ "$store" "$source_vm"
    meta
}
paste() {
    local label=$1 expect=$2
    qvm-run -q "$dest_vm" "exec python3 /home/user/clip484.py dst > /tmp/$label.log"
    key "$dest_vm.*L2E-DST" ctrl+shift+v
    shot "$label-paste"
    qvm-run -p "$dest_vm" "head -10 /tmp/$label.log" | tee "$label.received"
    awk -v expected="$expect" 'END {exit !index($0, expected)}' "$label.received"
    qvm-run -p "$dest_vm" "pkill -f '^python3 /home/user/clip484.py dst'"
}
draft() {
    install_set "$PWD"/qubes-manager-4.3.25-1.rcm484.fc41.noarch.rpm
    sha256sum /usr/lib/python3.13/site-packages/qubesmanager/clipboard.py
}
new_app "$dest_vm" fedora-44-xfce blue
start_app "$dest_vm"
swapped=yes
draft
echo "Stock GUI text paste"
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
        qvm-run -p "$source_vm" "pkill -f '^python3 /home/user/clip484.py src '"
        guest_copy srct rcm484-normal
        paste qube-text rcm484-normal
        viewer_copy accepted65 65000
        viewer_copy accepted256 256000
        before=$(sha256sum "$store" "$store.source" "$store.metadata" "$store.image")
        viewer_copy refused 300000
        test "$before" = "$(sha256sum "$store" "$store.source" "$store.metadata" "$store.image")"
        echo "300000 bytes refused; clipboard files unchanged"
    else
        paste "$phase" 'IMAGE 400x300'
    fi
    qvm-run -p "$source_vm" "pkill -f '^python3 /home/user/clip484.py src'"
done
