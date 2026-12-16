#!/bin/bash
# run as: flock /root/e2e/LOCK swap.sh <pr|rev> <qube>
# Installs the locally built qrexec dom0 RPMs without scriptlets (they only
# restart dom0's shared qrexec-policy-daemon), starts the qube so that its
# qrexec-daemon runs the new binary, then reinstalls the official RPMs.
set -u
R=/root/e2e/RV3QR1/rpms
var=$1 v=$2
pk="qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0"
echo "== $(date -u +%FT%TZ) swap to $var, start $v"
rpm -K $R/stock/*.rpm
rpm -Uvh --oldpackage --noscripts --notriggers $R/$var/qubes-core-qrexec-4*.rpm $R/$var/qubes-core-qrexec-libs-*.rpm $R/$var/qubes-core-qrexec-dom0-*.rpm 2>&1 | tail -3
rpm -q $pk; sha256sum /usr/sbin/qrexec-daemon
qvm-start -q $v; echo "qvm-start $v exit=$?"
p=$(pgrep -f "qrexec-daemon .* $v " | head -1)
echo "$v qrexec-daemon pid $p exe sha256 $(sha256sum /proc/$p/exe | cut -c1-64)"
rpm -Uvh --oldpackage --noscripts --notriggers $R/stock/*.rpm 2>&1 | tail -3
echo "-- restored:"; rpm -q $pk; sha256sum /usr/sbin/qrexec-daemon
rpm -V $pk && echo "rpm -V: clean"
echo "== $(date -u +%FT%TZ) swap done"
