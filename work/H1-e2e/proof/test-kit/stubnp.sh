#!/bin/bash
# real libxl stubdom, guest soft-resets without a partial request, then powers off.
# Watch whether xl notices the poweroff (guest disappears) or the guest is left in shutdown state.
v=$(cat /root/e2e/variant); out=/root/e2e/out/$v-stubdom-nopartial; mkdir -p $out
exec > >(tee $out/run.log) 2>&1
cd /root/e2e; ts() { date -u +%H:%M:%S; }
echo "== $(ts) variant=$v"
xl dmesg -c >/dev/null
xl create guest-stubdom-nopartial.cfg; g=$(xl domid xs-guest)
for i in $(seq 1 40); do
  sleep 6
  echo "$(ts) $(timeout 5 xl list | awk "NR>2{printf \"%s(d%s)[%s] \", \$1, \$2, \$5}") asan=$(ls /var/log/xen | grep -c asan)"
done
xl dmesg | grep -E "XSTEST|Test result"
grep -E "IN .*(SET_TARGET|RELEASE|INTRODUCE) " /var/log/xen/xenstored-trace.log | tail -8
grep -E "WATCH_EVENT \(@releaseDomain" /var/log/xen/xenstored-trace.log | tail -3
tail -6 /var/log/xen/xl-xs-guest.log
cat /var/log/xen/asan-xenstored* 2>/dev/null | head -40
cp /var/log/xen/xenstored-trace.log /var/log/xen/asan-xenstored* /var/log/xen/xl-*.log* /var/log/xen/console/guest-*.log $out/ 2>/dev/null
xl dmesg > $out/xl-dmesg.txt
