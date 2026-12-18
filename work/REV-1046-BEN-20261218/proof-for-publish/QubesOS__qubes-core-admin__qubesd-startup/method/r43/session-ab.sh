#!/bin/bash
# One A/B arm in the R4.3 lab dom0 (as root); copy of PERF-QUBESD-STARTUP-20261217 session-ab.sh with this lab's paths,
# its original package and its own test qube (vault, which has no net qube). Installs the arm's qubes-core-dom0 RPM, restarts qubesd, then the
# restart timing (3 warm-ups, 20 runs), the in-process load (10 runs, call counts), and functional checks: qvm-ls
# listing and order, qubes.xml as qubesd writes it on stop, lookups by name through the Admin API, one qube started
# and shut down, tracebacks in the qubesd journal. Restores the original package at the end.
# usage: systemd-run --unit rev1046-ab-<label> bash /root/rev1046/session-ab.sh <label> <rpm>
set -u
D=/root/rev1046
L=$1
RPM=$2
ORIG=$(cat "$D/ORIG_RPM")
O=$D/results
C=$O/checks-$L
mkdir -p "$O" "$C"
exec 9> "$D/session.lock"
flock -n 9 || { echo "another session holds $D/session.lock" > "$O/session-$L.log"; exit 1; }
exec > "$O/session-$L.log" 2>&1
wait_qubesd() { for i in $(seq 240); do qvm-ls --raw-list > /dev/null 2>&1 && return 0; sleep 0.5; done; return 1; }
START=$(date -u +%FT%TZ)
echo "== session $L start $START boot_id $(cat /proc/sys/kernel/random/boot_id)"
rpm -Uvh --oldpackage --replacepkgs "$RPM" > "$C/rpm-install.log" 2>&1 || { echo "install $RPM failed"; exit 1; }
systemctl restart qubesd; wait_qubesd
echo "installed $(rpm -q qubes-core-dom0), app.py sha256 $(sha256sum /usr/lib/python3.13/site-packages/qubes/app.py | cut -c1-16)"
echo "host load: $(cat /proc/loadavg); qubes $(qvm-ls --raw-list | wc -l), running $(qvm-ls --running --raw-list | wc -l)"
python3 "$D/restart.py" --label "$L" --out "$O"
python3 "$D/inproc.py" --store /var/lib/qubes/qubes.xml --label "inproc-$L" --out "$O" --runs 10
systemctl stop qubesd
sha256sum /var/lib/qubes/qubes.xml > "$C/qubes-xml.sha256"
cp /var/lib/qubes/qubes.xml "$C/qubes.xml"
systemctl start qubesd; wait_qubesd
qvm-ls --raw-data --fields NAME,CLASS,LABEL,TEMPLATE,NETVM > "$C/qvm-ls.txt"
for q in dom0 sys-firewall work e2e-pqs-000 e2e-pqs-099 "$(cat "$D/LAST_QUBE")" no-such-qube; do
    echo "$q: check=$(qvm-check -q "$q" 2>&1; echo $?) template=$(qvm-prefs "$q" template 2>&1) netvm=$(qvm-prefs "$q" netvm 2>&1) guivm=$(qvm-prefs "$q" guivm 2>&1)"
done > "$C/lookups.txt"
{ time qvm-start vault; } > "$C/start-stop.txt" 2>&1
qvm-run -p vault 'echo hello from $(hostname)' >> "$C/start-stop.txt" 2>&1
{ time qvm-shutdown --wait vault; } >> "$C/start-stop.txt" 2>&1
echo "state after shutdown: $(qvm-ls --raw-data --fields STATE vault)" >> "$C/start-stop.txt"
journalctl -u qubesd --since "$START" --no-pager > "$C/qubesd-journal.txt"
echo "tracebacks in the qubesd journal since $START: $(grep -c Traceback "$C/qubesd-journal.txt")"
rpm -Uvh --oldpackage --replacepkgs "$ORIG" > "$C/rpm-restore.log" 2>&1 || echo "RESTORE FAILED"
systemctl restart qubesd; wait_qubesd
echo "restored $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
echo "== session $L end $(date -u +%FT%TZ)"
touch "$O/done-$L"
