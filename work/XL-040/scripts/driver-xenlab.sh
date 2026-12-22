#!/bin/bash
set -euo pipefail
mkdir -p /srv/lanes/XL-040/tmp/logs
scp -rq /srv/lanes/XL-040/tmp/xtf-tests /srv/lanes/XL-040/tmp/run-xl040.sh aws:/tmp/xl040-stage/

ssh -o BatchMode=yes aws 'set -euo pipefail
for vm in XL-040-r44 XL-040-r43; do
  for d in /tmp/xl040-stage/xtf-tests/xl040-*; do
    /srv/qubes-lab/xenlab/bin/xenlab copy "$vm" "$d" /opt/xtf/tests/
  done
  /srv/qubes-lab/xenlab/bin/xenlab copy "$vm" /tmp/xl040-stage/run-xl040.sh /root/run-xl040.sh
  /srv/qubes-lab/xenlab/bin/xenlab ssh "$vm" "make -C /opt/xtf TESTS=\"\$(echo /opt/xtf/tests/xl040-*)\" -j4" < /dev/null
done
'

echo "=== r44 debug ==="
ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab ssh XL-040-r44 bash /root/run-xl040.sh all < /dev/null' > /srv/lanes/XL-040/tmp/logs/xen44-debug-run1.log 2>&1
ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab dmesg XL-040-r44' > /srv/lanes/XL-040/tmp/logs/xen44-debug-dmesg.log 2>&1

echo "=== r44 release (3 runs) ==="
ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab reboot XL-040-r44 release'
for i in 1 2 3; do
  ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab ssh XL-040-r44 bash /root/run-xl040.sh all < /dev/null' > "/srv/lanes/XL-040/tmp/logs/xen44-release-run$i.log" 2>&1
done
ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab dmesg XL-040-r44' > /srv/lanes/XL-040/tmp/logs/xen44-release-dmesg.log 2>&1

echo "=== r43 release (3 runs) ==="
for i in 1 2 3; do
  ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab ssh XL-040-r43 bash /root/run-xl040.sh all < /dev/null' > "/srv/lanes/XL-040/tmp/logs/xen43-release-run$i.log" 2>&1
done
ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab dmesg XL-040-r43' > /srv/lanes/XL-040/tmp/logs/xen43-release-dmesg.log 2>&1

echo "=== r43 debug ==="
ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab reboot XL-040-r43 debug'
ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab ssh XL-040-r43 bash /root/run-xl040.sh all < /dev/null' > /srv/lanes/XL-040/tmp/logs/xen43-debug-run1.log 2>&1
ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab dmesg XL-040-r43' > /srv/lanes/XL-040/tmp/logs/xen43-debug-dmesg.log 2>&1

echo "=== EXTRACT UPDATED BINARIES ==="
ssh -o BatchMode=yes aws '/srv/qubes-lab/xenlab/bin/xenlab ssh XL-040-r44 "cd /opt/xtf && tar -czf - tests/example/test-pv64-example tests/example/test-hvm64-example tests/debug-regs/test-hvm64-debug-regs tests/xsa-260/test-pv64-xsa-260 tests/xl040-*/test-pv64-* tests/xl040-*/test-hvm64-*" < /dev/null' > /srv/lanes/XL-040/tmp/xtf-bin.tar.gz

ls -lh /srv/lanes/XL-040/tmp/logs/ /srv/lanes/XL-040/tmp/xtf-bin.tar.gz
