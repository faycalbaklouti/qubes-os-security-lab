#!/bin/bash
# dom0 package swap for the K1 test: swap_qrexec.sh <patched|stock>
set -eu
D=/root/completion-20261212/EXP-U21
mkdir -p /root/e2e
exec 9>/root/e2e/LOCK
flock 9
echo "$(date -u +%FT%TZ) EXP-U21 swap qubes-core-qrexec{,-libs,-dom0} to $1" >> /root/e2e/SWAP.log
case "$1" in
  patched)
    rpm -Uvh "$D"/rpms/patched/qubes-core-qrexec-4.3.15-1.fc41u21k1.x86_64.rpm \
             "$D"/rpms/patched/qubes-core-qrexec-libs-4.3.15-1.fc41u21k1.x86_64.rpm \
             "$D"/rpms/patched/qubes-core-qrexec-dom0-4.3.15-1.fc41u21k1.x86_64.rpm ;;
  stock)
    rpm -K "$D"/rpms/stock/*.rpm
    rpm -Uvh --oldpackage "$D"/rpms/stock/*.rpm
    rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 && echo "rpm -V clean" ;;
  *) echo "usage: $0 patched|stock" >&2; exit 2 ;;
esac
rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0
sha256sum /usr/lib64/libqrexec-utils.so.* /usr/bin/qrexec-client
echo "$(date -u +%FT%TZ) EXP-U21 swap to $1 done" >> /root/e2e/SWAP.log
