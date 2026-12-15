#!/bin/bash
# EXP-U27 chain 9b: revised finding-01 fix (expiry check before the qubes are resumed): S3 run 7 where the rule expires during sleep,
# then a temporary rule without suspend (regression), then back to stock
set -u
S=/srv/qubes-lab/runs/EXP-U27/scripts; D0=/srv/e2e/u27/d0; T=/root/completion-20261212/EXP-U27/tools; LOG=/srv/qubes-lab/runs/EXP-U27/chain.log
step() { echo "$(date -u +%FT%TZ) STEP $*" >> $LOG; }
d0run() { timeout ${2:-900} $D0 "$T/run2.sh $1" < /dev/null >> $LOG 2>&1; }
until grep -q 'STEP chain8 done' $LOG; do sleep 20; done
step "chain9b start L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
$S/reboot-and-bringup.sh
step "swap to patched3 (qubes-core-dom0-4.3.53-3.u27, commit eda02065)"; $S/swap-core-dom0.sh patched3 >> $LOG 2>&1
step "S3 run 7 (patched3; rule expires during the 480 s sleep)"; $S/t4-suspend3.sh s3-expire-7-patched3 430 10 480 150
step "regression: plain expire (patched3)"; d0run "t4_plain_expire 45" 400
step "swap back to stock"; $S/swap-core-dom0.sh stock >> $LOG 2>&1
step "chain9b done"
