#!/bin/bash
# qubes-issues#10926 normal-use regression checks (lane IF1)
echo "### host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) (nested Qubes OS 4.3.2 lab if1 on lab host, KSM on at L0)"
rpm -q qubes-core-admin-client python3-qubesadmin
echo '$ qvm-create --class AppVM --template fedora-44-xfce --label red e2e-if1-r1'
qvm-create --class AppVM --template fedora-44-xfce --label red e2e-if1-r1; echo "[exit status $?]"
echo '$ qvm-remove -f e2e-if1-r1'
qvm-remove -f e2e-if1-r1; echo "[exit status $?]"
echo '$ qvm-check e2e-if1-r1'
qvm-check e2e-if1-r1; echo "[exit status $?]"
echo '$ qvm-remove -f e2e-if1-t2      # in use as default_template, nothing removed before it in this run'
qvm-remove -f e2e-if1-t2; echo "[exit status $?]"
for vm in work sys-firewall dom0 e2e-if1-nosuch; do
  echo "\$ python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind(\"$vm\").klass)'"
  python3 -c "import qubesadmin; print(qubesadmin.Qubes().domains.get_blind('$vm').klass)" 2>&1 | tail -1; echo "[exit status ${PIPESTATUS[0]}]"
done
echo '$ qvm-ls --raw-data --fields NAME,CLASS,STATE dom0 sys-firewall work'
qvm-ls --raw-data --fields NAME,CLASS,STATE dom0 sys-firewall work; echo "[exit status $?]"
echo '$ qvm-prefs dom0 klass'
qvm-prefs dom0 klass; echo "[exit status $?]"
