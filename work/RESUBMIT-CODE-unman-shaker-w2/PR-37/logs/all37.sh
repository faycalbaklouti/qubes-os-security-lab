#!/bin/bash
set -u
D=/root/e2e/RCUSW2/t37; cd $D; mkdir -p logs
note() { echo "$(date -u +%FT%TZ) RESUBMIT-CODE-unman-shaker-w2 $*" >> /root/e2e/SWAP.log; }
echo "$(date -u +%T) waiting for the earlier run's cleanup"
until [ -e /root/e2e/RCUSW2/CLEANED ]; do sleep 30; done
B=$(cat /proc/sys/kernel/random/boot_id)
note "START: templates fedora-42 and fedora-43-minimal installed as e2e-rcw2-f42 and e2e-rcw2-f43m with qvm-template (removed at the end), throwaway clones e2e-rcw2-doc-* and e2e-rcw2-bld-*, /srv/salt/qubes-doc and /srv/salt/qubes-builder during qubesctl runs for the unman/shaker#37 test; no dom0 package change besides the two templates (boot_id $B)"
finish() { flock -w 3600 /root/e2e/LOCK bash $D/t37.sh cleanup > logs/cleanup.log 2>&1; note "END: clones, both templates, /srv/salt/qubes-doc and /srv/salt/qubes-builder removed (boot_id $B)"; date -u +%FT%TZ > $D/DONE; }
trap finish EXIT
echo "$(date -u +%T) templates"
flock -w 3600 /root/e2e/LOCK bash t37.sh templates > logs/templates.log 2>&1
qvm-check -q e2e-rcw2-f42 && qvm-check -q e2e-rcw2-f43m || { echo "$(date -u +%T) template install failed: stopping"; exit 1; }
for f in qubes-doc qubes-builder; do for a in main pr37; do
  echo "$(date -u +%T) $f $a"
  flock -w 3600 /root/e2e/LOCK bash t37.sh apply $f $a > logs/apply-$f-$a.log 2>&1
  grep -q "Not enough memory" logs/apply-$f-$a.log logs/state-$f-$a-full.out 2>/dev/null && echo "$(date -u +%T) $f $a INVALID: not enough memory for the management qube"
done; done
echo "$(date -u +%T) done"
