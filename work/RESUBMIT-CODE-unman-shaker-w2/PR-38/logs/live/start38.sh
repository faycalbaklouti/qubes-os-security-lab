#!/bin/bash
cd /root/e2e/RCUSW2
echo "$(date -u +%FT%TZ) waiting for /root/e2e/LOCK" > start.log
flock -w 5400 /root/e2e/LOCK bash all38.sh > run.log 2>&1
echo "$(date -u +%FT%TZ) flock or run exit $?" >> start.log
[ -e DONE ] || date -u +%FT%TZ > DONE
