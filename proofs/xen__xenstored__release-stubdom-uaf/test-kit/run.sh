#!/bin/bash
# usage: run.sh <scenario>   scenario: control | write | read | lifecycle
sc=$1; v=$(cat /root/e2e/variant); out=/root/e2e/out/$v-$sc; mkdir -p $out
exec > >(tee $out/run.log) 2>&1
cd /root/e2e
ts() { date -u +%H:%M:%S.%3N; }
xsok() { timeout 10 xenstore-read /local/domain/0/name >/dev/null 2>&1 && echo "xenstored responds: yes" || echo "xenstored responds: NO"; }
echo "== $(ts) variant=$v scenario=$sc xenstored=$(readlink -f /proc/$(cat /run/xen/xenstored.pid)/exe)"
xl dmesg -c >/dev/null
case $sc in
control)
  xl create guest.cfg; sleep 25 ;;
write|read)
  cfg=guest.cfg; [ $sc = read ] && cfg=guest-nopartial.cfg
  xl create stub.cfg; stub=$(xl domid xs-stub); sleep 3
  xl create -p $cfg; g=$(xl domid xs-guest)
  echo "== $(ts) stub=$stub guest=$g"
  bin/settarget $stub $g
  echo "== $(ts) unpause guest"; xl unpause $g
  sleep 30
  if [ $sc = read ]; then
    echo "== $(ts) guest gone? $(xl domid xs-guest 2>&1)"; sleep 30
    echo "== $(ts) stub kept running 30 s after the guest died"
  fi ;;
stubdom|stubdom-nopartial)
  cfg=guest-stubdom.cfg; [ $sc = stubdom-nopartial ] && cfg=guest-stubdom-nopartial.cfg
  xl create $cfg; g=$(xl domid xs-guest); echo "== $(ts) guest=$g (stub domain created by libxl)"
  xl list
  sleep 150 ;;
lifecycle)
  xl create stub.cfg; d=$(xl domid xs-stub); sleep 3
  xenstore-write /local/domain/$d/data/e2e hello && echo "write: ok"
  echo "read back: $(xenstore-read /local/domain/$d/data/e2e)"
  xenstore-ls -p /local/domain/$d | head -20
  xl destroy $d; sleep 2
  xenstore-exists /local/domain/$d && echo "path still there: BAD" || echo "path removed after destroy: ok"
  xl create stub.cfg; d=$(xl domid xs-stub); sleep 5; xl destroy $d; sleep 2
  echo "second create/destroy done" ;;
esac
echo "== $(ts) after scenario"
xl list
xl dmesg | grep -E "XSTEST|XSSTUB|Test result|soft|d[0-9]+v0 .*(fail|error)" | head -40
pgrep -a xenstored || echo "xenstored process: GONE"
xsok
ls -la /var/log/xen/ | grep asan || echo "no ASan report"
cat /var/log/xen/asan-xenstored* 2>/dev/null | head -80
grep -E "SET_TARGET|RELEASE|INTRODUCE" /var/log/xen/xenstored-trace.log | tail -40
cp /var/log/xen/xenstored-trace.log /var/log/xen/asan-xenstored* /var/log/xen/xl-*.log* /var/log/xen/console/guest-*.log /var/lib/xen/qemu-* $out/ 2>/dev/null
xl dmesg > $out/xl-dmesg.txt
for d in $(xl list | awk "NR>2{print \$1}"); do xl destroy $d; done
