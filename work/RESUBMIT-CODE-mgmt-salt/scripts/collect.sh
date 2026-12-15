#!/bin/bash
set -eu
L=/srv/lanes/RESUBMIT-CODE-mgmt-salt
H=perf2bm
SSH="ssh -n -o BatchMode=yes -o ConnectTimeout=20"
[ "$($SSH $H cat /proc/sys/kernel/random/boot_id)" = "2b9452b8-8c8e-474c-81a2-e988c10e27da" ]
rm -rf $L/e2e-logs.new
mkdir -p $L/e2e-logs.new
$SSH $H 'tar cf - -C /root/e2e/RESUBMIT-CODE-mgmt-salt logs' | tar xf - -C $L/e2e-logs.new --strip-components=1
$SSH $H 'grep RESUBMIT-CODE-mgmt-salt /root/e2e/SWAP.log' > $L/e2e-logs.new/swap-log-lines.txt
rm -rf $L/e2e-logs
mv $L/e2e-logs.new $L/e2e-logs
ls $L/e2e-logs | wc -l
du -sh $L/e2e-logs
