#!/bin/bash
# chain 2 on perf2bm: the libxl-dependent arms again with the packages built from the final (shrunk) tree
set -u
cd /root/test-run/RESUBMIT-V3-core-admin-1029
for i in $(seq 1 120); do
  n=$(ls rpms/fix-xen-v7/*.rpm 2>/dev/null | wc -l)
  if [ "$n" = 6 ] && rpm -K --nosignature rpms/fix-xen-v7/*.rpm >/dev/null 2>&1; then break; fi
  sleep 5
done
[ "$n" = 6 ] || { echo "fix-xen-v7 incomplete ($n files)"; exit 2; }
rm -rf rpms/fix-xen-v6; mv rpms/fix-xen rpms/fix-xen-v6; mv rpms/fix-xen-v7 rpms/fix-xen
sha256sum rpms/fix-xen/*.rpm
rm -rf logs-chain1; mv logs logs-chain1
ARMS="stale fix xenonly reverted" FINAL=1 bash run.sh
