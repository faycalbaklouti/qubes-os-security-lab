#!/bin/bash
# EXP-U25-ver: run a script detached in a lab's dom0 (survives the console session) and wait for it.
#   d0bg.sh start <lab> <name> <script-file>     -> uploads and starts unit ver-<name>
#   d0bg.sh wait  <lab> <name> [max-seconds]     -> polls, then saves logs/<lab>-<name>.txt and prints D0BG_DONE <name> rc=<rc>
set -u
B=/lab/bin; L=/lab/logs
act=$1; lab=$2; name=$3
if [ "$act" = start ]; then
  { echo "mkdir -p /root/t/run; cat > /root/t/run/$name.sh <<'__VER_EOF__'"; cat "$4"; echo "__VER_EOF__"
    echo "rm -f /root/t/run/$name.rc /root/t/run/$name.out"
    echo "systemd-run --quiet --unit=t-$name --collect bash -c 'bash /root/t/run/$name.sh > /root/t/run/$name.out 2>&1; echo \$? > /root/t/run/$name.rc'"
    echo "sleep 1; systemctl is-active t-$name || true"; } | timeout 300 $B/d0.py "$lab" 240 -
else
  max=${4:-3600}; t0=$(date +%s)
  while :; do
    rc=$(echo "cat /root/t/run/$name.rc 2>/dev/null || echo RUNNING" | timeout 120 $B/d0.py "$lab" 60 - 2>/dev/null | tr -d '\r' | grep -E '^([0-9]+|RUNNING)$' | tail -1)
    if [ -n "$rc" ] && [ "$rc" != RUNNING ]; then break; fi
    [ $(( $(date +%s) - t0 )) -gt "$max" ] && { rc=TIMEOUT; break; }
    sleep 20
  done
  timeout 300 $B/d0.py "$lab" 120 --get /root/t/run/$name.out "$L/$lab-$name.txt" || echo "fetch failed"
  echo "D0BG_DONE $name rc=$rc lines=$(wc -l < "$L/$lab-$name.txt" 2>/dev/null)"
fi
