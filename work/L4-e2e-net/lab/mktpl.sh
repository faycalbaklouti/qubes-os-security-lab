#!/bin/bash
# L4 lane: clone fedora-44-xfce into a throwaway template and upgrade the
# already-installed qubes-core-agent* packages to the RPMs in <rpmdir> (dom0 path).
# The install runs detached inside the template (slow nested lab); we poll for it.
# usage: mktpl.sh <new-template> <rpmdir>
set -u
T=$1 D=$2
exec 9>/root/completion-20261212/L4/.qubesd.lock; flock -s 9   # no L4 qubesd restart while this runs
qr() { timeout ${QT:-600} qvm-run -q -p --no-gui -u root $T "$@"; }
qvm-kill $T >/dev/null 2>&1; qvm-remove -f $T >/dev/null 2>&1
qvm-clone -q fedora-44-xfce $T || exit 1
qvm-prefs $T memory 800; qvm-prefs $T maxmem 1200; qvm-prefs $T qrexec_timeout 1800
qvm-start -q $T || { echo START_FAILED; exit 1; }
for i in $(seq 1 120); do QT=60 qr true >/dev/null 2>&1 && break; sleep 10; done
qr 'rm -rf /root/l4rpms; mkdir /root/l4rpms'
for f in $D/*.rpm; do qr "cat > /root/l4rpms/$(basename $f)" < $f; done
qr 'cd /root/l4rpms; sha256sum *.rpm; rpm -qa "qubes-core-agent*" | sort > /root/l4-before.txt
L=""; for f in *.rpm; do n=$(rpm -qp --qf "%{NAME}" $f); rpm -q $n >/dev/null && L="$L ./$f"; done; echo "upgrading:$L"
rm -f /root/l4-install.done; nohup sh -c "dnf -y --disablerepo=\"*\" upgrade $L > /root/l4-install.log 2>&1; echo rc=\$? > /root/l4-install.done" >/dev/null 2>&1 < /dev/null &
echo launched'
for i in $(seq 1 120); do
  sleep 30
  out=$(QT=120 qr 'cat /root/l4-install.done 2>/dev/null')
  [ -n "$out" ] && break
done
echo "install $out"
QT=300 qr 'tail -5 /root/l4-install.log; echo "[installed after]"; rpm -qa "qubes-core-agent*" | sort; rpm -V $(rpm -qa "qubes-core-agent*") | grep -v "^.......T" | grep -v " c /" | head -5; echo "[verify end]"'
OK=$(QT=120 qr "rpm -q qubes-core-agent | grep -c '\\.l4pr'")
qvm-shutdown --wait --timeout 900 -q $T
if [ "$OK" = 1 ]; then echo MKTPL_DONE $T; else echo MKTPL_FAILED $T; fi
