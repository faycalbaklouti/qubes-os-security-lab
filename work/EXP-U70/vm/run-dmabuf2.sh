#!/bin/bash
set -u
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70
VM=$L/vm
H=$L/harness
cd "$VM"
./vm-stop.sh
TAG=tip ./vm-start.sh
for i in $(seq 1 60); do grep -a -q EXPU70_DOM0_READY serial.log 2>/dev/null && break; sleep 5; done
grep -a EXPU70_DOM0_READY serial.log
KOUT=$L/build/out-tip ./rebuild-harness.sh 2>&1 | grep -E 'PROBE_LOADED|rror'
install -m 0755 $H/dmabuf_test initrd/dmabuf_test
(cd initrd && find . | cpio -o -H newc --quiet | gzip -9) > guest-initrd.cpio.gz
sha256sum guest-initrd.cpio.gz $H/dmabuf_test
./vmssh "cat > /root/guest-initrd.cpio.gz" < guest-initrd.cpio.gz
./vmssh "cat > /root/dmabuf-test.sh; chmod +x /root/dmabuf-test.sh" < dmabuf-test.sh
./vmssh "/root/dmabuf-test.sh" 2>&1 | tee "$L/notes/dmabuf-tip-run2.log"
