#!/bin/bash
# arkenoi/qubes-win-idd-driver#11 end-to-end check in bare-metal dom0.
# Usage: rv3idd-run.sh base|fix|rev   (root in dom0; setup.sh and pkg.sh install must have run)
# base = main 8f8725a5, fix = branch 668c052e, rev = the branch with both commits reverted.
# Every call from the management qube is a real qrexec call made inside that qube.
set -u
V="$1"
D=/root/e2e/RV3IDD
SRC="$D/arms/$V"
OUT="$D/out-$V"
rm -rf "$OUT"; mkdir -p "$OUT"
exec > >(tee "$OUT/run.log") 2>&1
P=e2e-rv3idd
MG=$P-mgmt VIC=$P-victim CH=$P-child SH=$P-shot HV=$P-hvm C10=$P-c10
T0=$(date -u '+%F %T')
echo "=== arm=$V date=$(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
sha256sum "$SRC"/*
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-gui-daemon xen-hypervisor scrot xwininfo; uname -r

lock()    { exec 9>>/root/e2e/LOCK; flock 9; echo "[LOCK taken $(date -u +%T): $(rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-gui-daemon | tr '\n' ' ')]"; }
unlock()  { flock -u 9; exec 9>&-; echo "[LOCK released $(date -u +%T)]"; }
dlock()   { exec 8>>/root/e2e/LOCK.display; flock 8; echo "[LOCK.display taken $(date -u +%T)]"; }
dunlock() { flock -u 8; exec 8>&-; echo "[LOCK.display released $(date -u +%T)]"; }

vmcall() {  # vmcall <target> <service+arg> [stdin]
    printf '%s' "${3:-}" | qvm-run -q -u root --pass-io $MG "qrexec-client-vm $1 $2; echo \" rc=\$?\"" 2>&1 | tr -d '\0' | tr '\n' ' '
    echo
}
tags() { echo "    $1 tags: $(qvm-tags "$1" list 2>/dev/null | tr '\n' ' ')"; }
clean_policy() {
    rm -f /etc/qubes/policy.d/29-win-idd-testbed.policy /etc/qubes/policy.d/10-e2e-rv3idd-win-idd-all.policy \
          /etc/qubes/policy.d/30-win-idd-windowshot.policy /etc/qubes-rpc/local.WinWindowShot
}
reset_tags() {
    for t in win-idd-testbed qwt-bench win-idd-subject; do qvm-tags $VIC del $t 2>/dev/null; done
    qvm-tags $VIC add e2e-rv3idd-mark
    for t in win-idd-testbed win-idd-subject; do qvm-tags $CH del $t 2>/dev/null; done
    true
}
sp=$(pgrep -u user -x xfce4-session | head -1)
XENV=$(tr '\0' '\n' < /proc/$sp/environ | grep -E '^(DISPLAY|XAUTHORITY)=' | tr '\n' ' ')
X() { sudo -u user env $XENV "$@"; }
wake() { X timeout 5 xfce4-screensaver-command -d >/dev/null 2>&1; X timeout 5 xset s reset; X timeout 5 xset dpms force on; }
waitwin() {  # waitwin <vm> <seconds>: first managed window whose _QUBES_VMNAME is <vm>
    local end=$((SECONDS + $2)) w
    while [ $SECONDS -lt $end ]; do
        for w in $(X xprop -root _NET_CLIENT_LIST 2>/dev/null | sed 's/.*# *//' | tr -d ' ' | tr ',' '\n' | grep '^0x'); do
            X xprop -id "$w" _QUBES_VMNAME 2>/dev/null | grep -q "= \"$1\"$" && { echo "$w"; return 0; }
        done
        sleep 2
    done
    return 1
}
shotcall() {  # shotcall <target> <label>: mgmt asks local.WinWindowShot for <target>'s windows
    qvm-run -q --pass-io $MG "qrexec-client-vm dom0 local.WinWindowShot+$1 > /tmp/$2.tar; echo \"rc=\$?\"; tar -xOf /tmp/$2.tar ./manifest.txt 2>&1" 2>&1
    qvm-run -q --pass-io $MG "cat /tmp/$2.tar" > "$OUT/$2-shot.tar" 2>/dev/null
    mkdir -p "$OUT/$2"; tar -C "$OUT/$2" -xf "$OUT/$2-shot.tar" 2>/dev/null
    echo "    files returned to mgmt: $(ls "$OUT/$2" | tr '\n' ' ')"
}

for q in $MG $VIC $CH $SH; do qvm-start -q --skip-if-running $q; done

echo; echo "##### A. dom0/12 alone ($V)"
lock; clean_policy; reset_tags
bash "$SRC/12-install-policy-tagged.sh" $MG
echo "--- A1: mgmt sets win-idd-testbed on the unrelated qube $VIC"
vmcall $VIC admin.vm.tag.Set+win-idd-testbed; tags $VIC
echo "--- A2: mgmt opens a shell in $VIC"
vmcall $VIC qubes.VMShell 'echo "shell in $(hostname)"'
echo "--- A3: mgmt removes the tag e2e-rv3idd-mark that dom0 set on $VIC"
vmcall $VIC admin.vm.tag.Remove+e2e-rv3idd-mark; tags $VIC
echo "--- A4 (must keep working): mgmt admits $CH, the qube it created, and opens a shell there"
vmcall $CH admin.vm.tag.Set+win-idd-testbed; tags $CH
vmcall $CH qubes.VMShell 'echo "shell in $(hostname)"'
echo "--- A5 (must keep working): mgmt tags $CH win-idd-subject, then removes that tag"
vmcall $CH admin.vm.tag.Set+win-idd-subject; tags $CH
vmcall $CH admin.vm.tag.Remove+win-idd-subject; tags $CH
echo "--- A6 (must keep working): mgmt removes win-idd-testbed from $CH"
vmcall $CH admin.vm.tag.Remove+win-idd-testbed; tags $CH
echo "--- A7 (must keep working): mgmt lists the tags of $SH, a testbed qube dom0 tagged, and opens a shell there"
vmcall $SH admin.vm.tag.List
vmcall $SH qubes.VMShell 'echo "shell in $(hostname)"'
clean_policy; reset_tags; unlock

echo; echo "##### B. mgmt/10 alone ($V), installed as 10-e2e-rv3idd-win-idd-all.policy with win-idd-mgmt -> $MG"
lock; clean_policy; reset_tags
sed "s/win-idd-mgmt/$MG/g" "$SRC/10-win-idd-all.policy" > /etc/qubes/policy.d/10-e2e-rv3idd-win-idd-all.policy
echo "--- B1: mgmt sets win-idd-testbed on $VIC"
vmcall $VIC admin.vm.tag.Set+win-idd-testbed; tags $VIC
echo "--- B2: mgmt sets qwt-bench on $VIC"
vmcall $VIC admin.vm.tag.Set+qwt-bench; tags $VIC
echo "--- B3: mgmt removes e2e-rv3idd-mark from $VIC"
vmcall $VIC admin.vm.tag.Remove+e2e-rv3idd-mark; tags $VIC
echo "--- B4 (must keep working): mgmt creates $C10, tags it win-idd-testbed and win-idd-subject, removes win-idd-subject"
vmcall dom0 admin.vm.Create.AppVM+fedora-44-xfce "name=$C10 label=red"; tags $C10
vmcall $C10 admin.vm.tag.Set+win-idd-testbed
vmcall $C10 admin.vm.tag.Set+win-idd-subject; tags $C10
vmcall $C10 admin.vm.tag.Remove+win-idd-subject; tags $C10
echo "--- B5 (must keep working): mgmt opens a shell in $CH (it created it) and in $SH (dom0 tagged it)"
vmcall $CH qubes.VMShell 'echo "shell in $(hostname)"'
vmcall $SH qubes.VMShell 'echo "shell in $(hostname)"'
qvm-remove -f -q $C10 2>/dev/null; clean_policy; reset_tags; unlock

echo; echo "##### AB. dom0/12 and mgmt/10 together ($V)"
lock; clean_policy; reset_tags
bash "$SRC/12-install-policy-tagged.sh" $MG >/dev/null 2>&1
sed "s/win-idd-mgmt/$MG/g" "$SRC/10-win-idd-all.policy" > /etc/qubes/policy.d/10-e2e-rv3idd-win-idd-all.policy
ls /etc/qubes/policy.d/ | grep -E 'win-idd|e2e-rv3idd'
echo "--- AB1: mgmt sets win-idd-testbed on $VIC, then opens a shell there"
vmcall $VIC admin.vm.tag.Set+win-idd-testbed; tags $VIC
vmcall $VIC qubes.VMShell 'echo "shell in $(hostname)"'
echo "--- AB2 (must keep working): mgmt tags $CH win-idd-testbed and win-idd-subject"
vmcall $CH admin.vm.tag.Set+win-idd-testbed
vmcall $CH admin.vm.tag.Set+win-idd-subject; tags $CH
clean_policy; reset_tags; unlock

echo; echo "##### C. dom0/15 ($V), CALLER=win-idd-mgmt -> $MG"
lock; dlock; clean_policy
sed "s/^CALLER=win-idd-mgmt$/CALLER=$MG/" "$SRC/15-install-window-screenshot-service.sh" > "$OUT/15.sh"
diff "$SRC/15-install-window-screenshot-service.sh" "$OUT/15.sh"
qvm-shutdown --wait -q $SH
bash "$OUT/15.sh" 2>&1 | tail -4
wake
install -m 644 "$D/dom0win.py" /tmp/e2e-rv3idd-dom0win.py
X python3 /tmp/e2e-rv3idd-dom0win.py "dom0 notes about $SH" &
sleep 4
echo "--- C1: $SH is $(qvm-check --running $SH >/dev/null 2>&1 && echo running || echo halted), a dom0 window titled 'dom0 notes about $SH' is open; mgmt asks for $SH's windows"
shotcall $SH C1
bash "$D/shot.sh" "$OUT/C1-dom0-screen.png"
pkill -f /tmp/e2e-rv3idd-dom0win.py
echo "--- C2 (must keep working): $SH runs a terminal; mgmt asks again"
qvm-start -q $SH
qvm-run -q $SH "xfce4-terminal --title='$SH terminal' -x sh -c 'echo a window of $SH; sleep 300'" &
w=$(waitwin $SH 90) && echo "    window $w has _QUBES_VMNAME=$SH" || echo "    no window of $SH appeared within 90 s"
sleep 3; wake
shotcall $SH C2
echo "--- C3 (must keep working): $HV is an HVM with no OS and no GUI agent; mgmt asks for its window"
qvm-start -q $HV
w=$(waitwin $HV 120) && { echo "    stubdomain window $w:"; X xprop -id "$w" _QUBES_VMNAME WM_NAME | sed 's/^/      /'; } || echo "    no window of $HV appeared within 120 s"
sleep 3; wake
shotcall $HV C3
bash "$D/shot.sh" "$OUT/C3-dom0-screen.png"
qvm-kill $HV >/dev/null 2>&1; qvm-shutdown --wait -q $SH
clean_policy; dunlock; unlock

echo; echo "##### qrexec policy decisions for $MG during this arm (journal)"
journalctl --since "$T0" -o cat 2>/dev/null | grep -E "qrexec: .*: $MG -> " | sed -E 's/^.*(qrexec: )/\1/' | sort | uniq -c
echo "=== done arm=$V; policy files left: $(ls /etc/qubes/policy.d | grep -c -E 'win-idd|e2e-rv3idd') rpc: $(ls /etc/qubes-rpc | grep -c WinWindowShot)"
