#!/bin/bash
# EXP-U27 chain 9: revised finding-01 fix (expiry check before the qubes are resumed), S3 run where the rule expires during sleep
set -u
S=/srv/qubes-lab/runs/EXP-U27/scripts; LOG=/srv/qubes-lab/runs/EXP-U27/chain.log
step() { echo "$(date -u +%FT%TZ) STEP $*" >> $LOG; }
until grep -q 'STEP chain8 done' $LOG; do sleep 20; done
step "chain9 start L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
$S/reboot-and-bringup.sh
step "swap to patched3 (qubes-core-dom0-4.3.53-3.u27, commit eda02065)"; $S/swap-core-dom0.sh patched3 >> $LOG 2>&1
step "S3 run 7 (patched3; rule expires during the 480 s sleep)"; $S/t4-suspend3.sh s3-expire-7-patched3 430 10 480 150
step "swap back to stock"; $S/swap-core-dom0.sh stock >> $LOG 2>&1
step "chain9 done"
