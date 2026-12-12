#!/bin/bash
# PR QubesOS/qubes-vmm-xen#224, nested-lab run 2: normal dom0 -> qube qrexec with the PR xen-libs
# (regression), plus the failure-path check repeated 3 times per library. Run under the lab lock.
set -u
L=/root/completion-20261212/L3/log224b; mkdir -p $L
exec > >(tee -a $L/run.log) 2>&1
V=e2e-l3-b
echo "== $(date -u +%FT%TZ) nested lab dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM at L0: on (nested lab)"
fail() { unshare -m sh -c "mount --bind /dev/null /dev/xen/gntalloc && env $1 timeout 120 /usr/lib/qubes/qrexec-client -d $V user:true" >/dev/null 2>&1; echo $?; }
normal() { for i in 1 2 3; do r=$(timeout 300 qvm-run -q --pass-io $V 'echo ok' 2>&1); echo -n "call$i:$r "; done
  echo -n "| 5 MB through dom0 -> qube: $(head -c 5000000 /dev/zero | timeout 300 qvm-run -q --pass-io $V 'wc -c' 2>&1)"; echo; }
run() {
  echo "-- $1: $(rpm -q xen-libs) libxenvchan $(sha256sum /usr/lib64/libxenvchan.so.4.19.0 | cut -c1-16)"
  echo "   normal calls: $(normal)"
  for env in "" "MALLOC_PERTURB_=165"; do
    echo "   failing grant sharing, env '${env:-none}', 3 runs, exit codes: $(fail "$env") $(fail "$env") $(fail "$env")  (125 = clean failure, 139 = SIGSEGV)"
  done
  echo "   normal calls afterwards: $(normal)"
}
run "stock xen-libs"
rpm -Uvh --oldpackage --noscripts --notriggers --nodeps /root/completion-20261212/L3/xen-libs-4*.rpm 2>&1 | tail -1
run "PR xen-libs"
rpm -Uvh --oldpackage --noscripts --notriggers --nodeps /root/completion-20261212/L3/stock/xen-libs-4.19.6-7.fc41.x86_64.rpm 2>&1 | tail -1
echo "-- restored: $(rpm -q xen-libs) libxenvchan $(sha256sum /usr/lib64/libxenvchan.so.4.19.0 | cut -c1-16)"
rpm -V xen-libs && echo "rpm -V xen-libs: clean"
echo "== done $(date -u +%FT%TZ)"
