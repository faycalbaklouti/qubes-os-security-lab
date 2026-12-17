#!/bin/bash
# LEFTOVER-XFAM-20261217 live checks on perf2bm dom0: throwaway qubes only, no package swap, no qubesd restart.
set -u
D=/root/e2e/LEFTOVER-XFAM-20261217
BOOT=$(cat /proc/sys/kernel/random/boot_id)
KSM=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)
TPL=fedora-44-xfce
QS="e2e-xfam-gnt e2e-xfam-aud e2e-xfam-net"

echo "$(date -u +%FT%TZ) LEFTOVER-XFAM-20261217 START: throwaway qubes $QS (template $TPL), gntdev index test as root in e2e-xfam-gnt, features check_with_netvm read in dom0; no dom0 package change, no qubesd restart (boot_id $BOOT, KSM run=$KSM)" >> /root/e2e/SWAP.log

echo "=== LEFTOVER-XFAM-20261217 live checks $(date -u +%FT%TZ) host=$(hostname) boot_id=$BOOT ksm_run=$KSM"
echo "dom0: $(uname -r) $(rpm -q qubes-core-dom0 qubes-gui-daemon xen-hypervisor | tr '\n' ' ')"

echo "--- CHECK 1: features.check_with_netvm fallback used by qubesguidaemon/mic.py"
qvm-create -q --class AppVM --template "$TPL" --label red e2e-xfam-net
qvm-prefs e2e-xfam-net netvm ''
qvm-prefs e2e-xfam-net provides_network True
qvm-create -q --class AppVM --template "$TPL" --label red e2e-xfam-aud
qvm-prefs e2e-xfam-aud netvm e2e-xfam-net
qvm-features e2e-xfam-net supported-rpc.qubes.AudioInputDisable 1
echo "aud netvm=$(qvm-prefs e2e-xfam-aud netvm) aud own feature: '$(qvm-features e2e-xfam-aud supported-rpc.qubes.AudioInputDisable 2>&1)'"
python3 - <<'PY'
import qubes
app = qubes.Qubes()
aud = app.domains["e2e-xfam-aud"]
f = "supported-rpc.qubes.AudioInputDisable"
print("SERVER check_with_netvm(%s, False) = %r" % (f, aud.features.check_with_netvm(f, False)))
print("SERVER check_with_template(%s, False) = %r" % (f, aud.features.check_with_template(f, False)))
print("SERVER own value present = %r" % (f in aud.features))
PY
grep -n 'check_with_netvm' /usr/lib/python3*/site-packages/qubesguidaemon/mic.py

echo "--- CHECK 2: gntdev map index accumulation with the stock per-request limit"
qvm-create -q --class AppVM --template "$TPL" --label red e2e-xfam-gnt
qvm-prefs e2e-xfam-gnt netvm ''
qvm-start -q e2e-xfam-gnt
qvm-run -q -u root --pass-io e2e-xfam-gnt 'uname -r; modprobe xen_gntdev 2>/dev/null; echo "gntdev limit=$(cat /sys/module/xen_gntdev/parameters/limit)"; grep -i unpopulated /boot/config-$(uname -r) 2>/dev/null; cat /proc/sys/kernel/random/boot_id'
qvm-run -q -u root --pass-io e2e-xfam-gnt 'cat > /root/gntdev_cumulative; chmod +x /root/gntdev_cumulative; sha256sum /root/gntdev_cumulative' < "$D/gntdev_cumulative"
qvm-run -q -u root --pass-io e2e-xfam-gnt '/root/gntdev_cumulative; echo "exit=$?"; dmesg | tail -5'

echo "--- CLEANUP"
qvm-shutdown -q --wait --force e2e-xfam-gnt 2>&1
for q in $QS; do qvm-remove -q -f "$q" 2>&1; done
LEFT=$(qvm-ls --raw-list | grep -c '^e2e-xfam-' || true)
echo "qubes left: $LEFT"
echo "$(date -u +%FT%TZ) LEFTOVER-XFAM-20261217 END: removed $QS (qubes left: $LEFT); no dom0 package change (boot_id $BOOT)" >> /root/e2e/SWAP.log
