#!/bin/bash
# After the reboot: sys-firewall can't start with 309 connected qubes (/connected-ips too long for QubesDB), so the
# preloaded disposable can't start either. Turn preloading off, keep 316 qubes with one more AppVM, use vault (no net
# qube) for the start and stop check, and record the state.
set -u
E=/srv/e2e/REV-1046-BEN-20261218
C="ssh -F $E/r43/vm/mux/ssh_config dom0"
$C 'set -u
D=/root/rev1046
O=$D/results
exec > >(tee "$O/prep2.log") 2>&1
echo "== prep2 start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
for q in dom0 default-dvm; do echo "$q: $(qvm-features $q 2>&1 | grep -i preload | tr "\n" " ")"; done
qvm-features dom0 preload-dispvm-max 0 2>&1
qvm-features default-dvm preload-dispvm-max 0 2>&1
for i in $(seq 30); do qvm-ls --raw-list | grep -q "^disp" || break; sleep 2; done
qvm-ls --raw-list | grep "^disp" | xargs -r qvm-remove -f
echo "disposables left: $(qvm-ls --raw-list | grep -c "^disp")"
qvm-check -q e2e-pqs-304 2>/dev/null || qvm-create --class AppVM --label gray e2e-pqs-304
python3 $D/define-qubes.py
echo e2e-pqs-304 > $D/LAST_QUBE
echo $(( $(qvm-ls --raw-list | grep -v -c "^e2e-pqs-") )) > $D/BASE_QUBES
sed -i "s/qvm-start work;/qvm-start vault;/; s/qvm-run -p work /qvm-run -p vault /; s/qvm-shutdown --wait work;/qvm-shutdown --wait vault;/; s/--fields STATE work)/--fields STATE vault)/" $D/session-ab.sh
grep -n -E "qvm-start|qvm-run|qvm-shutdown|fields STATE" $D/session-ab.sh
echo "qubes $(qvm-ls --raw-list | wc -l), base $(cat $D/BASE_QUBES), last $(cat $D/LAST_QUBE), libvirt domains $(virsh -c xen:/// list --all --name | grep -c .), running: $(qvm-ls --running --raw-list | tr "\n" " ")"
echo "== prep2 end $(date -u +%FT%TZ)"'
