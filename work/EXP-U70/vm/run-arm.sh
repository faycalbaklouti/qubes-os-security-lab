#!/bin/bash
set -u
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70
VM=$L/vm
TAG=$1
ARM=$2
cd "$VM"
./vm-stop.sh
[ -f "dom0-bzImage-$TAG" ] || cp "$L/build/out-$TAG/arch/x86/boot/bzImage" "dom0-bzImage-$TAG"
sha256sum "dom0-bzImage-$TAG"
TAG=$TAG ./vm-start.sh
for i in $(seq 1 60); do grep -a -q EXPU70_DOM0_READY serial.log 2>/dev/null && break; sleep 5; done
grep -a EXPU70_DOM0_READY serial.log
KOUT=$L/build/out-$TAG ./rebuild-harness.sh 2>&1 | grep -E 'PROBE_LOADED|rror'
./vmssh "cat > /root/pv-remap-test.sh; chmod +x /root/pv-remap-test.sh" < pv-remap-test.sh
./vmssh "/root/pv-remap-test.sh $ARM" 2>&1 | tee "$L/notes/pv-remap-$ARM.log"
