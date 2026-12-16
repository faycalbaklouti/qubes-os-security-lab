#!/bin/bash
# RESUBMIT-V3-core-admin: one arm. usage: arm.sh LABEL stock|patched|keep
#   package swap (unless keep) -> dom0 reboot -> bring-up -> temporary rules without suspend -> temporary rules across an S3 sleep
set -u
LABEL=$1; PKG=$2; W=/srv/e2e/runs/RESUBMIT-V3-core-admin; D0=/srv/e2e/lab-rv3ca/d0
CALL="bash /root/completion-20261212/RESUBMIT-V3-core-admin/tools/call4.sh"
exec >> $W/logs/arm-$LABEL.log 2>&1
echo "==== $(date -u +%FT%TZ) arm $LABEL package=$PKG"
[ "$PKG" = keep ] || bash $W/scripts/swap.sh $PKG
bash $W/scripts/reboot-bringup.sh
bash $W/scripts/push-tools.sh
timeout 300 $D0 "$CALL push_tools setup" < /dev/null | tail -n 3
timeout 200 $D0 "$CALL mk_bad setup" < /dev/null
bash $W/scripts/f1-plain.sh f1-plain-$LABEL 40 70
python3 $W/scripts/analyze-f1.py $W/out/f1-plain-$LABEL > /dev/null
bash $W/scripts/f1-run.sh f1-s3-$LABEL 300 405 40 45 300 0
python3 $W/scripts/analyze-f1.py $W/out/f1-s3-$LABEL > /dev/null
python3 $W/scripts/verify-run.py $W/out/f1-plain-$LABEL $W/out/f1-s3-$LABEL
echo "==== $(date -u +%FT%TZ) arm $LABEL done"
