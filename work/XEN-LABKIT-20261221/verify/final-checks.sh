#!/bin/bash
set -u
cd /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-20261221/verify
echo "xenlab sha256 $(sha256sum /srv/qubes-lab/xenlab/bin/xenlab | cut -c1-64)" > final-checks.txt
for s in verify extra-checks readme-check race-check flow-check; do
  ts=$(date -u +%Y%m%dT%H%M%SZ)
  bash $s.sh > final-$s-$ts.log 2>&1 < /dev/null
  echo "$s rc=$? log=final-$s-$ts.log" >> final-checks.txt
done
echo FINAL-CHECKS-DONE >> final-checks.txt
