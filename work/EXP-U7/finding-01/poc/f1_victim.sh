#!/bin/bash
# Runs in the second (victim) qube: time an ordinary qrexec call to dom0, 5 per second.
for i in $(seq 1 "${1:-120}"); do
  s=$(date +%s%N)
  qrexec-client-vm dom0 qubes.GetRandomizedTime >/dev/null 2>&1
  rc=$?
  e=$(date +%s%N)
  echo "$(date -u -d "@$((s/1000000000))" +%T) call_ms=$(( (e - s) / 1000000 )) rc=$rc"
  sleep 0.2
done
