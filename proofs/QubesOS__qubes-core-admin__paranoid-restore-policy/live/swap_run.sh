#!/bin/bash
# Run under: flock /root/e2e/LOCK bash swap_run.sh
# swap qubes-core-dom0 4.3.53-1 -> 4.3.53-1.fix8481, AFTER cases, revert.
cd /root/e2e/sec-track-c-8481 || exit 1
STOCK=qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
FIX=qubes-core-dom0-4.3.53-1.fix8481.fc41.noarch.rpm
ts() { date -u +%FT%TZ; }
revert() {
  echo "== $(ts) revert to stock"
  rpm -Uvh --oldpackage "$STOCK" 2>&1 | tail -3
  rpm -q qubes-core-dom0
  echo "rpm -V qubes-core-dom0:"; rpm -V qubes-core-dom0; echo "(rpm -V rc=$?)"
  systemctl is-active qubesd qubes-qrexec-policy-daemon
  grep -c DispVM /etc/qubes/policy.d/85-admin-backup-restore.policy
  echo "$(ts) sec-track-c-8481 END qubes-core-dom0 reverted to $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')(same pre-existing /var/run/qubes mode drift as before swap)" >> /root/e2e/SWAP.log
}
echo "== $(ts) lock held; host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) KSM=$(cat /sys/kernel/mm/ksm/run)"
sha256sum "$STOCK" "$FIX"
rpm -K "$STOCK"
echo "baseline rpm -V:"; rpm -V qubes-core-dom0
echo "$(ts) sec-track-c-8481 START qubes-core-dom0 4.3.53-1.fc41 -> 4.3.53-1.fix8481.fc41 (QubesOS/qubes-issues#8481 paranoid restore policy test; revert to stock signed 4.3.53-1.fc41)" >> /root/e2e/SWAP.log
trap revert EXIT
echo "== $(ts) install patched"
rpm -Uvh "$FIX" 2>&1 | tail -3
rpm -q qubes-core-dom0
rpm -V qubes-core-dom0
systemctl is-active qubesd qubes-qrexec-policy-daemon
grep -nE 'DispVM|default_template|default_dispvm|notes.Set|tag.Get' /etc/qubes/policy.d/85-admin-backup-restore.policy
sleep 3
timeout 900 bash case.sh after-case1-ignore-missing bk1 --paranoid-mode --auto-close --ignore-missing > after-case1.log 2>&1
qvm-remove -f e2e-8481-app e2e-8481-ndisp >> after-case1.log 2>&1
timeout 900 bash case.sh after-case2-skip-broken bk1 --paranoid-mode --auto-close --skip-broken > after-case2.log 2>&1
qvm-remove -f e2e-8481-ndisp >> after-case2.log 2>&1
timeout 900 bash case.sh after-case3-regression-normal bk2 --auto-close > after-case3.log 2>&1
echo "== $(ts) after cases done"
