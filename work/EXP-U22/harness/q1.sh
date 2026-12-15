#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/EXP-U22
for d in out-pilot out-pilot2 out-smoke out-verify; do echo "== $d"; ls -la --time-style=+%H:%M:%S $d | head -20; for s in logs crashes; do [ -d $d/$s ] && { echo "-- $d/$s"; ls -la --time-style=+%H:%M:%S $d/$s | head -40; }; done; done
echo "== pilot logs: signatures"
for f in out-pilot/logs/fuzz-*.log out-pilot2/logs/fuzz-*.log; do [ -f "$f" ] || continue; echo "--- $f"; grep -a -h -E "^U22-|SUMMARY: |runtime error:" "$f" | sed -E "s/0x[0-9a-f]+/0xN/g" | cut -c1-240 | sort | uniq -c | sort -rn | head -12; done
echo "== podman state"
podman ps -a --format "{{.Names}} {{.Status}}" | grep -i u22 || echo "no u22 containers"
echo "== cores 26-31 load"
top -b -n1 | head -5
mpstat -P 26,27,28,29,30,31 1 1 2>/dev/null | tail -7 || true
