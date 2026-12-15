#!/bin/bash
# redo the #705 template (first build failed silently) and the #705 patched run
cd /root/completion-20261212/L4
mv logs/s705-pr705.log logs/run1/s705-pr705-INVALID-stock-template.log 2>/dev/null
./mktpl.sh e2e-l4-t705 rpms/rpm-pr705 > logs/mktpl-t705.log 2>&1
tail -n 1 logs/mktpl-t705.log
grep -q MKTPL_DONE logs/mktpl-t705.log || exit 1
while [ ! -f logs/trackB.done ]; do sleep 60; done
exec 8>/root/e2e/LOCK; flock 8
./s705.sh pr705 e2e-l4-t705 > logs/s705-pr705.log 2>&1
echo "p7 end $(date -u +%FT%TZ)"
