#!/bin/bash
# One profiling arm in the R4.4 lab dom0 (as root): install the arm's qubes-core-dom0 RPM, restart qubesd, profile one
# qubesd start until the Admin API answers (profile-qubesd.sh), print the profile tables (prof_tables.py) and run the
# in-process load of qubes.xml with call counts (inproc.py).
# usage: systemd-run --unit pqm-prof-<label> bash /root/pqm/profile-session.sh <label> <rpm>
set -u
D=/root/pqm
L=$1
RPM=$2
O=$D/results
exec 9> "$D/session.lock"
flock -n 9 || { echo "another session holds $D/session.lock" > "$O/prof-$L.log"; exit 1; }
exec > "$O/prof-$L.log" 2>&1
wait_qubesd() { for i in $(seq 240); do qvm-ls --raw-list > /dev/null 2>&1 && return 0; sleep 0.5; done; return 1; }
echo "== prof $L start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
rpm -Uvh --oldpackage --replacepkgs "$RPM" > "$O/rpm-$L.log" 2>&1 || { echo "install $RPM failed"; exit 1; }
systemctl restart qubesd
wait_qubesd
echo "installed $(rpm -q qubes-core-dom0), app.py sha256 $(sha256sum /usr/lib/python3.13/site-packages/qubes/app.py | cut -c1-16)"
echo "host load: $(cat /proc/loadavg); qubes $(qvm-ls --raw-list | wc -l), running $(qvm-ls --running --raw-list | wc -l)"
bash "$D/profile-qubesd.sh" "$L" "$O" > /dev/null
python3 "$D/prof_tables.py" "$O/qubesd-$L.prof" "$L" > "$O/tables-$L.md" 2>&1
python3 "$D/callers.py" "$O/qubesd-$L.prof" > "$O/callers-$L.txt" 2>&1
python3 "$D/inproc.py" --store /var/lib/qubes/qubes.xml --label "inproc-$L" --out "$O" --runs 10
echo "== prof $L end $(date -u +%FT%TZ)"
touch "$O/done-prof-$L"
