#!/bin/bash
D=/root/e2e/audit
exec >> "$D/runner.log" 2>&1
echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client qubes-gui-daemon xen-runtime
echo "== rpm -V before"
rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client qubes-gui-daemon qubes-core-dom0-linux
echo "== rpm -V before end"
export TST_DEBTPL=test-d13x
chain_net() {
  python3 "$D/net_tst.py" setup walk probe reqfail reqfix reqrevert harden prs cleanup
  echo "== $(date -u +%FT%TZ) net done"
}
chain_open() {
  python3 "$D/openinvm_tst.py" test-d13x:fix fedora-44-xfce
  echo "== $(date -u +%FT%TZ) openinvm done"
  python3 "$D/misc_tst.py" unpacker fedora-44-xfce test-d13x
  python3 "$D/misc_tst.py" unicopy fedora-44-xfce test-d13x
  python3 "$D/misc_tst.py" h1 test-d13x
  python3 "$D/misc_tst.py" h1 fedora-44-xfce
  python3 "$D/misc_tst.py" connectudp test-d13x
  echo "== $(date -u +%FT%TZ) misc done"
}
chain_net &
chain_open &
wait
echo "== rpm -V after"
rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client qubes-gui-daemon qubes-core-dom0-linux
echo "== rpm -V after end"
tail -3 /root/e2e/SWAP.log
qvm-ls --raw-list | grep test | paste -sd' '
ls /etc/qubes/policy.d | grep -i tst
echo "== all done $(date -u +%FT%TZ)"
