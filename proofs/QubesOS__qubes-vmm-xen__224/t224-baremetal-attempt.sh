#!/bin/bash
# PR QubesOS/qubes-vmm-xen#224: libxenvchan_server_init() failure path, in dom0's qrexec-client.
# Run under flock /root/e2e/LOCK. Makes grant sharing fail for ONE qrexec-client process only:
# a private mount namespace bind-mounts /dev/null over /dev/xen/gntalloc, so the gntalloc ioctl
# fails (ENOTTY) on the same code path as an exhausted gntalloc limit (ENOSPC). Nothing global changes.
set -u
# --nodeps: python3-xen and xen-runtime require xen-libs = 2001:4.19.6-7.fc41 exactly; the lab build differs only in the
# dist tag (.fc41.l3pr224), so only xen-libs is swapped and the stock RPM is reinstalled right after.
L=/root/e2e/L3/log224; mkdir -p $L
exec > >(tee -a $L/run.log) 2>&1
V=e2e-l3-b
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
qvm-start -q $V 2>/dev/null
run() {
  echo "-- $1: $(rpm -q xen-libs) libxenvchan $(sha256sum /usr/lib64/libxenvchan.so.4.19.0 | cut -c1-16)"
  echo "   normal qvm-run: $(timeout 30 qvm-run -q --pass-io $V 'echo ok')"
  for env in "" "MALLOC_PERTURB_=165"; do
    out=$(unshare -m sh -c "mount --bind /dev/null /dev/xen/gntalloc && env $env timeout 60 /usr/lib/qubes/qrexec-client -d $V user:true" 2>&1); rc=$?
    sig=""; [ $rc -gt 128 ] && [ $rc -lt 160 ] && sig=" (signal $((rc-128)))"
    echo "   qrexec-client with grant sharing failing, env '${env:-none}': exit=$rc$sig; output: $(echo "$out" | tail -n 2 | tr '\n' ' ' | cut -c1-220)"
  done
  echo "   normal qvm-run afterwards: $(timeout 30 qvm-run -q --pass-io $V 'echo ok')"
}
run "stock xen-libs"
rpm -Uvh --oldpackage --noscripts --notriggers --nodeps /root/e2e/L3/rpms/xen-224/xen-libs-4*.rpm 2>&1 | tail -2
run "PR xen-libs (4.19.6-7 + patch 0640 = PR's 0630)"
rpm -Uvh --oldpackage --noscripts --notriggers --nodeps /root/e2e/L3/stock-f41/xen-libs-4.19.6-7.fc41.x86_64.rpm 2>&1 | tail -2
echo "-- restored: $(rpm -q xen-libs) libxenvchan $(sha256sum /usr/lib64/libxenvchan.so.4.19.0 | cut -c1-16)"
rpm -V xen-libs && echo "rpm -V xen-libs: clean"
qvm-shutdown -q --wait $V
echo "== done $(date -u +%FT%TZ)"
