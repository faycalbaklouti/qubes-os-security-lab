#!/bin/bash
L=/root/e2e/RESUBMIT-CODE-mgmt-salt
KIND=$1; NAME=$2
mkdir -p $L/logs
nohup setsid bash $L/$KIND.sh $NAME > $L/logs/$KIND-$NAME.out 2>&1 < /dev/null &
echo "started $KIND $NAME pid $! on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) at $(date -u +%FT%TZ)"
