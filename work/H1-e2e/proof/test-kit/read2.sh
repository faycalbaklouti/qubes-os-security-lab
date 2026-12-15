#!/bin/bash
# read scenario, long version: keep the stub running and watch when the guest disappears
v=$(cat /root/e2e/variant); out=/root/e2e/out/$v-read-long; mkdir -p $out
exec > >(tee $out/run.log) 2>&1
cd /root/e2e; ts() { date -u +%H:%M:%S; }
echo "== $(ts) variant=$v"
xl dmesg -c >/dev/null
xl create stub.cfg; stub=$(xl domid xs-stub); sleep 3
xl create -p guest-nopartial.cfg; g=$(xl domid xs-guest)
bin/settarget $stub $g; xl unpause $g
for i in $(seq 1 36); do
  sleep 5
  st=$(timeout 5 xl list $g 2>/dev/null | awk "NR==2{print \$5}")
  echo "$(ts) guest d$g state=[${st:-gone}] xenstored=$(pgrep -c xenstored) asan=$(ls /var/log/xen | grep -c asan)"
  [ -z "$st" ] && [ -z "$gone" ] && gone=$(ts)
done
echo "== guest gone at ${gone:-never}"
xl dmesg | grep -E "XSTEST|XSSTUB|Test result"
grep -E "IN .*(SET_TARGET|RELEASE|INTRODUCE) \(($stub|$g) " /var/log/xen/xenstored-trace.log
grep -E "@releaseDomain" /var/log/xen/xenstored-trace.log | tail -5
cat /var/log/xen/asan-xenstored* 2>/dev/null | head -60
cp /var/log/xen/xenstored-trace.log /var/log/xen/asan-xenstored* /var/log/xen/xl-*.log* $out/ 2>/dev/null
xl dmesg > $out/xl-dmesg.txt
