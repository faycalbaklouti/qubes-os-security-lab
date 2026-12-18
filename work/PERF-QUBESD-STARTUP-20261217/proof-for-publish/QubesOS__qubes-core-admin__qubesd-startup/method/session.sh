#!/bin/bash
# One measurement session in dom0 (as root), run as a transient unit: restart timing (3 warm-ups, 20 runs),
# in-process load on a copy of qubes.xml (10 runs), one qubesd start under cProfile.
# usage: systemd-run --unit pqs-<label> bash /root/pqs/session.sh <label>
set -u
D=/root/pqs
L=$1
O=$D/results
mkdir -p "$O"
exec 9> "$D/session.lock"
flock -n 9 || { echo "another session holds $D/session.lock" > "$O/session-$L.log"; exit 1; }
exec > "$O/session-$L.log" 2>&1
echo "== session $L start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-core-dom0)"
echo "host load at start: $(cat /proc/loadavg); xl: $(xl list | tail -n +2 | wc -l) domains"
python3 "$D/restart.py" --label "$L" --out "$O"
python3 "$D/inproc.py" --store /var/lib/qubes/qubes.xml --label "inproc-$L" --out "$O" --runs 10
bash "$D/profile-qubesd.sh" "$L" "$O" > /dev/null
echo "== session $L end $(date -u +%FT%TZ)"
touch "$O/done-$L"
