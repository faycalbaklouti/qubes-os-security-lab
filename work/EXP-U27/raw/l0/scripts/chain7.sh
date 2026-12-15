#!/bin/bash
# EXP-U27 chain 7: patched S3 run where the temporary rule expires while dom0 sleeps (run 4 woke ~7 s before expiry)
set -u
S=/srv/qubes-lab/runs/EXP-U27/scripts; LOG=/srv/qubes-lab/runs/EXP-U27/chain.log
step() { echo "$(date -u +%FT%TZ) STEP $*" >> $LOG; }
until grep -q 'STEP chain6 done' $LOG; do sleep 30; done
step "chain7 start L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
$S/reboot-and-bringup.sh
step "swap to patched"; $S/swap-core-dom0.sh patched >> $LOG 2>&1
step "S3 run 6 (patched; rule expires during the 480 s sleep)"; $S/t4-suspend3.sh s3-expire-6-patched 430 10 480 150
step "swap back to stock"; $S/swap-core-dom0.sh stock >> $LOG 2>&1
step "chain7 done"
