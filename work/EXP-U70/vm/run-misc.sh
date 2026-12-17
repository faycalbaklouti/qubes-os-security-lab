#!/bin/bash
set -u
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70
VM=$L/vm
cd "$VM"
./vm-stop.sh
TAG=tip ./vm-start.sh
for i in $(seq 1 60); do grep -a -q EXPU70_DOM0_READY serial.log 2>/dev/null && break; sleep 5; done
grep -a EXPU70_DOM0_READY serial.log
KOUT=$L/build/out-tip ./rebuild-harness.sh 2>&1 | grep -E 'PROBE_LOADED|rror'
for s in evtfd-test.sh dmabuf-test.sh; do
	./vmssh "cat > /root/$s; chmod +x /root/$s" < $s
done
./vmssh "ITERS=20000 /root/evtfd-test.sh" 2>&1 | tee "$L/notes/evtfd-tip.log"
./vmssh "/root/dmabuf-test.sh" 2>&1 | tee "$L/notes/dmabuf-tip.log"
