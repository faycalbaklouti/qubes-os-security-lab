#!/bin/bash
# read scenario with an explicit "xl destroy" of the guest while the stand-in stub keeps running
v=$(cat /root/e2e/variant); out=/root/e2e/out/$v-read-destroy; mkdir -p $out
exec > >(tee $out/run.log) 2>&1
cd /root/e2e; ts() { date -u +%H:%M:%S; }
echo "== $(ts) variant=$v"
for d in $(xl list | awk "NR>2{print \$2}"); do xl destroy $d; done
xl list
xl dmesg -c >/dev/null
xl create stub.cfg; stub=$(xl domid xs-stub); sleep 3
xl create -p guest-nopartial.cfg; g=$(xl domid xs-guest)
bin/settarget $stub $g; xl unpause $g
sleep 30
echo "== $(ts) xl destroy $g (stub d$stub keeps running)"; timeout 30 xl destroy $g; echo "destroy rc=$?"
for i in $(seq 1 8); do sleep 5; echo "$(ts) $(timeout 5 xl list | awk "NR>2{printf \"%s(d%s)[%s] \", \$1, \$2, \$5}") xenstored=$(pgrep -c xenstored) asan=$(ls /var/log/xen | grep -c asan)"; done
xl dmesg | grep -E "XSTEST|XSSTUB|Test result"
grep -E "IN .*(SET_TARGET|RELEASE|INTRODUCE) \(($stub|$g) " /var/log/xen/xenstored-trace.log
cat /var/log/xen/asan-xenstored* 2>/dev/null | head -60
cp /var/log/xen/xenstored-trace.log /var/log/xen/asan-xenstored* /var/log/xen/xl-*.log* $out/ 2>/dev/null
xl dmesg > $out/xl-dmesg.txt
