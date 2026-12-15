#!/bin/bash
for i in 1 2 3 4 5 6; do
  echo "$(date -u +%T) $(python3 /srv/e2e/scripts/qmp.py lab-u27v cmd '{"execute":"query-status"}' | cut -c1-60) $(tail -n 1 /srv/e2e/runs/EXP-U27-ver/out/f1-s3-patched/L0.log | cut -c1-120)"
  sleep 4
done
