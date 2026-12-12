#!/bin/bash
# Run under: flock /root/e2e/LOCK /root/e2e/L3/swap-start.sh <family> <variant> <qube>...
# Installs the given locally built dom0 RPMs (no scriptlets: they only restart dom0's own
# qrexec-policy-daemon / qubes-db-dom0 service, which must not be restarted on this shared host),
# starts the given qubes so that their per-qube dom0 daemon (qrexec-daemon / qubesdb-daemon) runs
# the new binary, then reinstalls the stock RPMs and verifies them with rpm -V.
set -u
fam=$1 var=$2; shift 2
R=/root/e2e/L3/rpms
S=/root/e2e/L3/stock-f41
L=/root/e2e/L3/swaplog; mkdir -p $L
log=$L/$fam-$var.log
exec > >(tee -a $log) 2>&1
echo "== $(date -u +%FT%TZ) swap $fam -> $var, start: $*"
case $fam in
  qrexec) pk="qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0"; bins="/usr/sbin/qrexec-daemon /usr/bin/qrexec-client /etc/qubes-rpc/policy.RegisterArgument"
          files="$R/$var/rpms/qubes-core-qrexec-4*.rpm $R/$var/rpms/qubes-core-qrexec-libs-*.rpm $R/$var/rpms/qubes-core-qrexec-dom0-*.rpm"
          stock="$S/qubes-core-qrexec-4*.rpm $S/qubes-core-qrexec-libs-*.rpm $S/qubes-core-qrexec-dom0-*.rpm";;
  qubesdb) pk="qubes-db qubes-db-libs qubes-db-dom0 python3-qubesdb"; bins="/usr/sbin/qubesdb-daemon /usr/lib64/libqubesdb.so"
          files="$R/$var/rpms/qubes-db-4*.rpm $R/$var/rpms/qubes-db-libs-*.rpm $R/$var/rpms/qubes-db-dom0-*.rpm $R/$var/rpms/python3-qubesdb-*.rpm"
          stock="$S/qubes-db-4*.rpm $S/qubes-db-libs-*.rpm $S/qubes-db-dom0-*.rpm $S/python3-qubesdb-*.rpm";;
  xen) pk="xen-libs"; bins="/usr/lib64/libxenvchan.so.4.19.0"
       files="$R/$var/xen-libs-4*.rpm"; stock="$S/xen-libs-4*.rpm";;
esac
rpm -q $pk; sha256sum $bins
rpm -Uvh --oldpackage --noscripts --notriggers $files 2>&1 | grep -v '^\s*$' | tail -6
echo "-- installed $var:"; rpm -q $pk; sha256sum $bins
for v in "$@"; do s=$(date +%s); qvm-start -q $v; echo "qvm-start $v exit=$? ($(( $(date +%s)-s )) s)"; done
case $fam in
  qrexec) for v in "$@"; do p=$(pgrep -f "qrexec-daemon .* $v " | head -1); echo "$v qrexec-daemon pid $p exe sha256 $(sha256sum /proc/$p/exe | cut -c1-64)"; done;;
  qubesdb) for v in "$@"; do x=$(xl domid $v); p=$(pgrep -f "qubesdb-daemon $x $v" | head -1); echo "$v qubesdb-daemon pid $p exe sha256 $(sha256sum /proc/$p/exe | cut -c1-64)"; done;;
esac
rpm -Uvh --oldpackage --noscripts --notriggers $stock 2>&1 | grep -v '^\s*$' | tail -6
echo "-- restored stock:"; rpm -q $pk; sha256sum $bins
rpm -V $pk && echo "rpm -V $pk: clean"
echo "== $(date -u +%FT%TZ) swap done"
