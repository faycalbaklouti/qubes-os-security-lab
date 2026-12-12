#!/bin/bash
# arkenoi/qubes-win-idd-driver#11 end-to-end check on bare-metal host dom0.
# Usage: ark-run.sh base|pr   (run as root in dom0, under flock /root/e2e/LOCK)
set -u
V="$1"
D=/root/e2e/L7/ark
SRC="$D/ark-$V"
OUT="$D/out-$V"
rm -rf "$OUT"; mkdir -p "$OUT"
exec > >(tee "$OUT/run.log") 2>&1
MG=e2e-l7-mgmt
XA=/run/lightdm/user/xauthority
echo "=== variant=$V date=$(date -u +%FT%TZ)"
sha256sum "$SRC"/*
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 xen-hypervisor; uname -r

cleanup_policy() {
    rm -f /etc/qubes/policy.d/29-win-idd-testbed.policy /etc/qubes/policy.d/30-win-idd-windowshot.policy \
          /etc/qubes/policy.d/30-e2e-l7-win-idd-all.policy /etc/qubes-rpc/local.WinWindowShot
    for q in e2e-l7-victim e2e-l7-child e2e-l7-shot; do
        qvm-tags $q del win-idd-testbed 2>/dev/null; done
    qvm-tags e2e-l7-child del created-by-$MG 2>/dev/null
    true
}
cleanup_policy
qvm-start -q $MG 2>/dev/null; qvm-start -q e2e-l7-victim 2>/dev/null; qvm-start -q e2e-l7-child 2>/dev/null
qvm-shutdown --wait -q e2e-l7-shot 2>/dev/null

# the child qube stands in for a qube that e2e-l7-mgmt created: qubesd gives such qubes created-by-<creator>
qvm-tags e2e-l7-child add created-by-$MG

vmcall() { # vmcall <target> <service> [stdin]
    printf '%s' "${3:-}" | qvm-run -q -u root --pass-io $MG "qrexec-client-vm $1 $2; echo \"rc=\$?\"" 2>&1
}

echo; echo "##### A. dom0/12-install-policy-tagged.sh ($V)"
bash "$SRC/12-install-policy-tagged.sh" $MG
echo "--- A1: mgmt tags an unrelated qube (e2e-l7-victim) with win-idd-testbed"
vmcall e2e-l7-victim admin.vm.tag.Set+win-idd-testbed | tr -d '\0'; echo
echo "victim tags now: $(qvm-tags e2e-l7-victim list | tr '\n' ' ')"
echo "--- A2: mgmt runs a shell in e2e-l7-victim through qubes.VMShell"
vmcall e2e-l7-victim qubes.VMShell 'echo "shell in $(hostname) as $(id -un)"'
echo "--- A3: mgmt sets an arbitrary other tag (qwt-bench) on e2e-l7-victim"
vmcall e2e-l7-victim admin.vm.tag.Set+qwt-bench | tr -d '\0'; echo
echo "victim tags now: $(qvm-tags e2e-l7-victim list | tr '\n' ' ')"
qvm-tags e2e-l7-victim del qwt-bench 2>/dev/null
echo "--- A4 (regression): mgmt admits a qube it created (e2e-l7-child, tag created-by-$MG)"
vmcall e2e-l7-child admin.vm.tag.Set+win-idd-testbed | tr -d '\0'; echo
echo "child tags now: $(qvm-tags e2e-l7-child list | tr '\n' ' ')"
vmcall e2e-l7-child qubes.VMShell 'echo "shell in $(hostname) as $(id -un)"'
echo "--- A5 (regression): mgmt removes the testbed tag from the child again"
vmcall e2e-l7-child admin.vm.tag.Remove+win-idd-testbed | tr -d '\0'; echo
echo "child tags now: $(qvm-tags e2e-l7-child list | tr '\n' ' ')"
cleanup_policy; qvm-tags e2e-l7-child add created-by-$MG

echo; echo "##### B. mgmt/10-win-idd-all.policy ($V), installed as 30-e2e-l7-win-idd-all.policy with win-idd-mgmt -> $MG"
sed "s/win-idd-mgmt/$MG/g" "$SRC/10-win-idd-all.policy" > /etc/qubes/policy.d/30-e2e-l7-win-idd-all.policy
echo "--- B1: mgmt tags e2e-l7-victim with win-idd-testbed"
vmcall e2e-l7-victim admin.vm.tag.Set+win-idd-testbed | tr -d '\0'; echo
echo "victim tags now: $(qvm-tags e2e-l7-victim list | tr '\n' ' ')"
echo "--- B2: mgmt sets another tag (qwt-bench) on e2e-l7-victim"
vmcall e2e-l7-victim admin.vm.tag.Set+qwt-bench | tr -d '\0'; echo
echo "victim tags now: $(qvm-tags e2e-l7-victim list | tr '\n' ' ')"
qvm-tags e2e-l7-victim del qwt-bench 2>/dev/null
echo "--- B3 (regression): mgmt admits its own child"
vmcall e2e-l7-child admin.vm.tag.Set+win-idd-testbed | tr -d '\0'; echo
echo "child tags now: $(qvm-tags e2e-l7-child list | tr '\n' ' ')"
cleanup_policy; qvm-tags e2e-l7-child add created-by-$MG

echo; echo "##### C. dom0/15-install-window-screenshot-service.sh ($V), CALLER=win-idd-mgmt -> $MG"
sed "s/^CALLER=win-idd-mgmt$/CALLER=$MG/" "$SRC/15-install-window-screenshot-service.sh" > "$OUT/15.sh"
diff "$SRC/15-install-window-screenshot-service.sh" "$OUT/15.sh"
XWI=0; rpm -q xwininfo >/dev/null || { rpm -i /root/e2e/L7/rpms/xwininfo-*.rpm && XWI=1; }; echo "xwininfo: $(rpm -q xwininfo) (installed by this run: $XWI)"
qvm-tags e2e-l7-shot add win-idd-testbed
bash "$OUT/15.sh" 2>&1 | tail -4
# a dom0-only window whose title mentions the (halted) testbed qube's name
install -m 644 "$D/dom0win.py" /tmp/e2e-l7-dom0win.py; sudo -u user env DISPLAY=:0 XAUTHORITY=$XA python3 /tmp/e2e-l7-dom0win.py "dom0 notes about e2e-l7-shot" &
WPID=$!
sleep 4
echo "--- C1: e2e-l7-shot is $(qvm-check --running e2e-l7-shot >/dev/null 2>&1 && echo running || echo halted); mgmt asks for its windows"
qvm-run -q --pass-io $MG 'qrexec-client-vm dom0 local.WinWindowShot+e2e-l7-shot > /tmp/shot.tar; echo "rc=$?"; tar -tvf /tmp/shot.tar 2>&1 | head; tar -xOf /tmp/shot.tar ./manifest.txt 2>/dev/null' 2>&1
qvm-run -q --pass-io $MG 'cat /tmp/shot.tar' > "$OUT/C1-shot.tar" 2>/dev/null
mkdir -p "$OUT/C1"; tar -C "$OUT/C1" -xf "$OUT/C1-shot.tar" 2>/dev/null; ls -la "$OUT/C1"
bash $D/shot.sh "$OUT/C1-dom0-screen.png"
echo "--- C2 (regression): start e2e-l7-shot with a real window, ask again"
qvm-start -q e2e-l7-shot
qvm-run -q e2e-l7-shot 'xfce4-terminal --title="e2e-l7-shot terminal" -x sh -c "echo window of the e2e-l7-shot qube; sleep 300"' &
sleep 40
qvm-run -q --pass-io $MG 'qrexec-client-vm dom0 local.WinWindowShot+e2e-l7-shot > /tmp/shot2.tar; echo "rc=$?"; tar -tvf /tmp/shot2.tar 2>&1 | head; tar -xOf /tmp/shot2.tar ./manifest.txt 2>/dev/null' 2>&1
qvm-run -q --pass-io $MG 'cat /tmp/shot2.tar' > "$OUT/C2-shot.tar" 2>/dev/null
mkdir -p "$OUT/C2"; tar -C "$OUT/C2" -xf "$OUT/C2-shot.tar" 2>/dev/null; ls -la "$OUT/C2"
bash $D/shot.sh "$OUT/C2-dom0-screen.png"
kill $WPID 2>/dev/null
qvm-shutdown --wait -q e2e-l7-shot
[ "$XWI" = 1 ] && rpm -e xwininfo
cleanup_policy
qvm-tags e2e-l7-child del created-by-$MG 2>/dev/null
echo "=== done; policy files left: $(ls /etc/qubes/policy.d | grep -c -E 'win-idd|e2e-l7') rpc: $(ls /etc/qubes-rpc | grep -c WinWindowShot)"
