#!/bin/bash
# RESUBMIT-V3-core-admin: copy the tools into the lab's dom0
set -u
W=/srv/e2e/runs/RESUBMIT-V3-core-admin; D0=/srv/e2e/lab-rv3ca/d0; T=/root/completion-20261212/RESUBMIT-V3-core-admin/tools
timeout 30 $D0 "mkdir -p $T /root/completion-20261212/RESUBMIT-V3-core-admin/runs" < /dev/null
for f in $W/tools/*; do timeout 30 $D0 "cat > $T/$(basename $f)" < $f; done
timeout 30 $D0 "cd $T && sha256sum *" < /dev/null > $W/logs/tools-in-dom0.sha256
( cd $W/tools && sha256sum * ) | diff - $W/logs/tools-in-dom0.sha256 && echo TOOLS_IDENTICAL_IN_DOM0
