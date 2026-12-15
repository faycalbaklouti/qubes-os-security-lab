#!/bin/bash
set -u
D=/root/test
L=$D/log224; mkdir -p $L
ARM=$1
exec > >(tee -a $L/run-$ARM.log) 2>&1
V=work
echo "== $(date -u +%FT%TZ) arm=$ARM dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) $(uname -r) xen $(xl info | awk '/^xen_version/{print $3}') (nested lab, KSM on at L0)"
echo "-- $(rpm -q xen-libs) libxenvchan $(sha256sum /usr/lib64/libxenvchan.so.4.19.0 | cut -c1-16) rpm -V xen-libs: $(rpm -V xen-libs >/dev/null 2>&1 && echo clean || echo changed)"
fail() { unshare -m sh -c "mount --bind /dev/null /dev/xen/gntalloc && env $1 timeout 120 /usr/lib/qubes/qrexec-client -d $V user:true" >/dev/null 2>&1; echo $?; }
show() { unshare -m sh -c "mount --bind /dev/null /dev/xen/gntalloc && env $1 timeout 120 /usr/lib/qubes/qrexec-client -d $V user:true" 2>&1 | tail -2 | sed 's/^/      /'; }
normal() { for i in 1 2 3; do r=$(timeout 300 qvm-run -q --pass-io $V 'echo ok' 2>&1); echo -n "call$i:$r "; done
  echo -n "| 5 MB through dom0 -> qube: $(head -c 5000000 /dev/zero | timeout 300 qvm-run -q --pass-io $V 'wc -c' 2>&1)"; echo; }
echo "   normal calls: $(normal)"
for env in "" "MALLOC_PERTURB_=165"; do
  echo "   failing grant sharing, env '${env:-none}', 3 runs, exit codes: $(fail "$env") $(fail "$env") $(fail "$env")  (125 = clean failure, 139 = SIGSEGV)"
  echo "   one more run with its output:"; show "$env"
done
echo "   normal calls afterwards: $(normal)"
echo "== done $(date -u +%FT%TZ)"
