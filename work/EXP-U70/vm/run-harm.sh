#!/bin/bash
set -u
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70
VM=$L/vm
TAG=$1
ARM=$2
cd "$VM"
./vm-stop.sh
TAG=$TAG ./vm-start.sh
for i in $(seq 1 60); do grep -a -q EXPU70_DOM0_READY serial.log 2>/dev/null && break; sleep 5; done
grep -a EXPU70_DOM0_READY serial.log
KOUT=$L/build/out-$TAG ./rebuild-harness.sh 2>&1 | grep -E 'PROBE_LOADED|rror'
./vmssh "cat > /root/memhog.new && mv /root/memhog.new /root/memhog && chmod +x /root/memhog" < $L/harness/memhog
./vmssh "cat > /root/pv-harm-test.sh; chmod +x /root/pv-harm-test.sh" < pv-harm-test.sh
./vmssh "/root/pv-harm-test.sh $ARM" 2>&1 | tee "$L/notes/pv-harm-$ARM.log"
