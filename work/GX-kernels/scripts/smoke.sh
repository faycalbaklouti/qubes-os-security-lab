#!/bin/bash
# Run in perf2bm dom0 as root: smoke.sh <kver>
# Boots a throwaway qube with the kernel in PVH (default) and PV mode, checks it, removes it.
set -uo pipefail
K=$1
Q=e2e-gx-smoke
L=/root/e2e/GX-build/smoke-$K
mkdir -p $L
qvm-check -q $Q 2>/dev/null && { echo "$Q exists already"; exit 1; }
qvm-create -C AppVM -t fedora-44-xfce -l red $Q || exit 1
qvm-prefs $Q kernel $K
qvm-prefs $Q netvm ''
qvm-prefs $Q memory 2000
qvm-prefs $Q maxmem 2000
qvm-prefs $Q vcpus 2
fail=0
for mode in pvh pv; do
  echo "===== $K virt_mode=$mode"
  qvm-prefs $Q virt_mode $mode
  if ! timeout 300 qvm-start $Q; then
    echo "START FAILED ($mode)"; fail=1
    cp /var/log/xen/console/guest-$Q.log $L/console-$mode.log 2>/dev/null
    timeout 120 qvm-kill $Q 2>/dev/null
    continue
  fi
  timeout 60 qvm-run -q -p -u root $Q 'cat > /root/hello.ko' < /root/e2e/GX-build/hello-$K.ko
  timeout 300 qvm-run -q -p -u root $Q 'bash -s' > $L/check-$mode.log 2>&1 <<'EOS'
echo "uname: $(uname -r)"
echo "cmdline: $(cat /proc/cmdline)"
echo "virt: $(cat /sys/hypervisor/guest_type 2>/dev/null)"
echo "--- dmesg kasan/kmemleak"
dmesg | grep -i -E 'kasan|kmemleak'
echo "--- BUG/WARN in dmesg"
dmesg | grep -E 'BUG:|WARNING:|Oops|Call Trace' | head -20
echo "--- kmemleak scan"
mount -t debugfs none /sys/kernel/debug 2>/dev/null
ls -l /sys/kernel/debug/kmemleak
echo scan > /sys/kernel/debug/kmemleak
sleep 5
echo scan > /sys/kernel/debug/kmemleak
echo "kmemleak entries: $(grep -c '^unreferenced object' /sys/kernel/debug/kmemleak)"
head -40 /sys/kernel/debug/kmemleak
echo "--- modprobe"
modprobe -v xen-blkback; echo "rc=$?"
modprobe -v xen-netback; echo "rc=$?"
modprobe -v xen-gntalloc; echo "rc=$?"
modprobe -v loop; echo "rc=$?"
lsmod | grep -E '^(xen|loop)' 
echo "--- out-of-tree module"
insmod /root/hello.ko; echo "insmod rc=$?"; dmesg | grep "gx hello"; rmmod hello; echo "rmmod rc=$?"
echo "--- block/net"
lsblk -o NAME,SIZE,TYPE,MOUNTPOINT
ip -br link
echo "--- dmesg tail"
dmesg | tail -15
echo "--- BUG/WARN after modprobe"
dmesg | grep -E 'BUG:|WARNING:|Oops|Call Trace' | head -20
EOS
  echo "qvm-run rc=$?"
  cat $L/check-$mode.log
  timeout 300 qvm-shutdown --wait $Q || { timeout 60 qvm-kill $Q; fail=1; }
  cp /var/log/xen/console/guest-$Q.log $L/console-$mode.log 2>/dev/null
done
timeout 120 qvm-remove -f $Q
qvm-check -q $Q 2>/dev/null && { echo "REMOVE FAILED"; fail=1; }
echo "smoke fail=$fail"
exit $fail
