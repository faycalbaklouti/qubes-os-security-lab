#!/bin/bash
# launch-when-capacity.sh MAIN FIX: start host-run.sh on the first KVM host
# that reports capacity; both are checked every 10 minutes.
MAIN=$1
FIX=$2
S="ssh -n -o BatchMode=yes -o ControlMaster=no -o ControlPath=none -o ConnectTimeout=20 -o ServerAliveInterval=30"
for i in $(seq 1 36); do
    for h in aws4 aws3; do
        out=$($S $h sh /srv/e2e/scripts/lab-capacity.sh 4 2>&1 | tail -n 1)
        echo "$(date -u +%H:%M) $h $out"
        case "$out" in *"CAPACITY OK"*)
            echo "STARTED on $h (boot_id $($S $h cat /proc/sys/kernel/random/boot_id))"
            $S $h "cd /srv/e2e/u46fable && rm -rf out && bash host-run.sh $MAIN $FIX > host-run.log 2>&1; echo \"HOST-RUN-EXIT \$?\" >> host-run.log; tail -n 2 host-run.log; echo containers left: \$(podman ps -a --format '{{.Names}}' | grep -c openqa-test-server)"
            echo "DONE on $h"
            exit 0;;
        esac
    done
    sleep 600
done
echo "NO CAPACITY in 6 hours"
exit 1
