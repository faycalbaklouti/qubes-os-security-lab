#!/bin/bash
cd /srv/lanes/RESUBMIT-CODE-core-admin-w2c
run() { nice -n 10 /srv/lanes/RESUBMIT-CODE-core-admin-w2c/tools/ct.sh $1 ./run-tests -q -p no:cacheprovider > /srv/lanes/RESUBMIT-CODE-core-admin-w2c/logs/full-$1.log 2>&1; echo "$1 rc=$? $(tail -1 /srv/lanes/RESUBMIT-CODE-core-admin-w2c/logs/full-$1.log)" >> /srv/lanes/RESUBMIT-CODE-core-admin-w2c/logs/full-summary.txt; }
: > /srv/lanes/RESUBMIT-CODE-core-admin-w2c/logs/full-summary.txt
run base & run new-1019 & run new-1021 & wait
run new-1022 & run new-1023 & run new-1024 & wait
echo FULL-DONE >> /srv/lanes/RESUBMIT-CODE-core-admin-w2c/logs/full-summary.txt
