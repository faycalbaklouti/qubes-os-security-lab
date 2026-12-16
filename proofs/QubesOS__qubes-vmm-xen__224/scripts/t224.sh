#!/bin/bash
# One test arm in dom0: forced vchan server init failures, then normal qrexec use.
# Usage: t224.sh <arm> <qube> <munmap-log.so>
set -u
ARM=$1 V=$2 SHIM=$3
echo "== $(date -u +%FT%TZ) arm=$ARM dom0 $(uname -r) xen $(xl info | awk '/^xen_version/{print $3}') dom0 KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0)"
echo "-- $(rpm -q xen-libs) libxenvchan $(sha256sum /usr/lib64/libxenvchan.so.4.19.0 | cut -c1-16) rpm -V xen-libs: $(rpm -V xen-libs >/dev/null 2>&1 && echo clean || echo changed)"
fail() { unshare -m sh -c "mount --bind /dev/null $1 && env $2 timeout 120 /usr/lib/qubes/qrexec-client -d $V user:true" >/dev/null 2>&1; echo $?; }
show() { unshare -m sh -c "mount --bind /dev/null $1 && env LD_PRELOAD=$SHIM $2 timeout 120 /usr/lib/qubes/qrexec-client -d $V user:true" 2>&1 | awk '!/^munmap/ || /, 65536\)$/' | tail -4 | sed 's/^/      /'; }
normal() { for i in 1 2 3; do r=$(timeout 300 qvm-run -q --pass-io $V 'echo ok' 2>&1); echo -n "call$i:$r "; done
  echo -n "| 5 MB through dom0 -> qube: $(head -c 5000000 /dev/zero | timeout 300 qvm-run -q --pass-io $V 'wc -c' 2>&1)"; }
echo "   normal calls: $(normal)"
for dev in /dev/xen/gntalloc /dev/xen/evtchn; do
  for env in "" "MALLOC_PERTURB_=165"; do
    echo "   $dev unusable, env '${env:-none}', 3 runs, exit codes: $(fail $dev "$env") $(fail $dev "$env") $(fail $dev "$env")  (125 = clean failure, 139 = SIGSEGV)"
    echo "   one more run, with munmap() calls of ring size (65536) logged:"; show $dev "$env"
  done
done
echo "   normal calls afterwards: $(normal)"
echo "== done $(date -u +%FT%TZ)"
