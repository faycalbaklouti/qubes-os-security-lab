#!/bin/sh
# run the new tests N times to check for flakiness
cd "$(dirname "$0")"
podman run --rm -v "$PWD:/w:Z" -w /w/qubes-core-admin qca-f41 sh -c '
pass=0; fail=0
for i in $(seq 1 "$1"); do
  if PYTHONPATH=test-packages:/w/qubes-core-qrexec python3 -m unittest qubes.tests.backup.TC_30_BackupTargetVM >/tmp/o 2>&1; then pass=$((pass+1)); else fail=$((fail+1)); cat /tmp/o; fi
  grep -i "never retrieved\|Leftover\|Unhandled\|ResourceWarning" /tmp/o
done
echo "pass=$pass fail=$fail"' sh "$1"
