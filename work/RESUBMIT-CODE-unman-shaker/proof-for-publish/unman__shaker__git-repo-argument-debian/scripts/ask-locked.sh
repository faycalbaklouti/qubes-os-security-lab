#!/bin/bash
cd /root/e2e/RCUS || exit 1
exec > ask-run.log 2>&1
echo "QUEUED $(date -u +%FT%TZ)"
flock -w 7200 /root/e2e/LOCK flock -w 1800 /root/e2e/LOCK.display bash -c '
    echo "LOCKED $(date -u +%FT%TZ)"
    bash ask.sh start && for arm in main pr reverted; do bash ask.sh arm $arm; done
    echo "RUN_EXIT=$?"
    bash ask.sh stop
'
echo "DONE exit=$? $(date -u +%FT%TZ)"
echo ASKDONE > ask.done
