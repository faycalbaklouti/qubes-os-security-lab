#!/bin/bash
D=/root/e2e/EXP-U40
exec >> "$D/runner.log" 2>&1
echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client qubes-gui-daemon xen-runtime
echo "== rpm -V before"
rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client qubes-gui-daemon qubes-core-dom0-linux
echo "== rpm -V before end"
export U40_DEBTPL=e2e-exp-u40-d13x
chain_net() {
  python3 "$D/net_u40.py" setup walk probe u27fail u27fix u27revert harden prs cleanup
  echo "== $(date -u +%FT%TZ) net done"
}
chain_open() {
  python3 "$D/openinvm_u40.py" e2e-exp-u40-d13x:fix fedora-44-xfce
  echo "== $(date -u +%FT%TZ) openinvm done"
  python3 "$D/misc_u40.py" unpacker fedora-44-xfce e2e-exp-u40-d13x
  python3 "$D/misc_u40.py" unicopy fedora-44-xfce e2e-exp-u40-d13x
  python3 "$D/misc_u40.py" k1 e2e-exp-u40-d13x
  python3 "$D/misc_u40.py" k1 fedora-44-xfce
  python3 "$D/misc_u40.py" connectudp e2e-exp-u40-d13x
  echo "== $(date -u +%FT%TZ) misc done"
}
chain_net &
chain_open &
wait
echo "== rpm -V after"
rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client qubes-gui-daemon qubes-core-dom0-linux
echo "== rpm -V after end"
tail -3 /root/e2e/SWAP.log
qvm-ls --raw-list | grep e2e-exp-u40 | paste -sd' '
ls /etc/qubes/policy.d | grep -i u40
echo "== all done $(date -u +%FT%TZ)"
