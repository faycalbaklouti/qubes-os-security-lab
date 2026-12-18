#!/bin/bash
# Follow-up session in the R4.4 lab dom0 (as root), started after ab-lab.sh: functional checks and 10 restarts of the
# qubes-core-dom0 RPM built from the final sort key head (the A/B used a build from before the import removal), the
# original package restored, then the in-process A/B of lab-inproc.sh.
# usage: systemd-run --unit pqm-final bash /root/pqm/final-session.sh
set -u
D=/root/pqm
while systemctl is-active -q pqm-ab; do sleep 10; done
O=$D/results/ab-sk2
mkdir -p "$O"
ORIG=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
wait_qubesd() { for i in $(seq 240); do qvm-ls --raw-list > /dev/null 2>&1 && return 0; sleep 0.5; done; return 1; }
{
echo "== sk2 start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
sha256sum $D/rpms/qubes-core-dom0-4.4.1-1.pqmsk2.fc41.noarch.rpm
rpm -Uvh --oldpackage --replacepkgs $D/rpms/qubes-core-dom0-4.4.1-1.pqmsk2.fc41.noarch.rpm > /dev/null 2>&1
systemctl restart qubesd; wait_qubesd
echo "installed $(rpm -q qubes-core-dom0); qubesvm.py imports adminvm: $(grep -c 'import qubes.vm.adminvm' /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py)"
python3 $D/restart2.py --label sk2-sk2-r1 --out "$O" --warmup 1 --runs 10 --pause 3
bash $D/checks.sh "$O/checks-sk2"
rpm -Uvh --oldpackage --replacepkgs "$ORIG" > /dev/null 2>&1
systemctl restart qubesd; wait_qubesd
echo "restored $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
echo "== sk2 end $(date -u +%FT%TZ)"
} > "$O/ab.log" 2>&1
touch "$O/done"
bash $D/lab-inproc.sh 50 main ep sk nv pr1046 pr1046sk
