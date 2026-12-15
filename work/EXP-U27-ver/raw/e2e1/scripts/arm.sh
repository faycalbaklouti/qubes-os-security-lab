#!/bin/bash
# EXP-U27-ver: one arm of the finding-01 proof. usage: arm.sh LABEL stock|patched|keep WA TA TB PRE GAP POST
#   package swap (unless keep) -> dom0 reboot -> bring-up -> temporary rules without suspend -> temporary rules across an S3 sleep
set -u
LABEL=$1; PKG=$2; WA=$3; TA=$4; TB=$5; PRE=$6; GAP=$7; POST=$8; W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/arm-$LABEL.log 2>&1
echo "==== $(date -u +%FT%TZ) arm $LABEL package=$PKG"
[ "$PKG" = keep ] || bash $W/scripts/swap.sh $PKG
bash $W/scripts/reboot-bringup.sh
bash $W/push-tools.sh
timeout 300 /srv/e2e/lab-u27v/d0 "bash /root/completion-20261212/EXP-U27-ver/tools/call.sh push_tools setup" < /dev/null | tail -n 3
timeout 200 /srv/e2e/lab-u27v/d0 "bash /root/completion-20261212/EXP-U27-ver/tools/call.sh mk_bad setup" < /dev/null
bash $W/f1-plain.sh f1-plain-$LABEL 40 70
python3 $W/analyze-f1.py $W/out/f1-plain-$LABEL > /dev/null
bash $W/f1-run.sh f1-s3-$LABEL $TA $TB $PRE $GAP $POST $WA
python3 $W/analyze-f1.py $W/out/f1-s3-$LABEL > /dev/null
echo "==== $(date -u +%FT%TZ) arm $LABEL done"
