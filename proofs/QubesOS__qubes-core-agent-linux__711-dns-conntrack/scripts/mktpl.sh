#!/bin/bash
set -u
. /root/lab/lib.sh
T=$1 RPMS=$2 TAG=$3
say "template $T: clone of fedora-44-xfce, qubes-core-agent packages upgraded from $RPMS"
qvm-kill "$T" >/dev/null 2>&1; qvm-remove -f "$T" >/dev/null 2>&1
qvm-clone -q fedora-44-xfce "$T" || { echo CLONE_FAILED; exit 1; }
qvm-prefs "$T" memory 800; qvm-prefs "$T" maxmem 1200
start "$T" || { echo START_FAILED; exit 1; }
r "$T" 'rm -rf /root/rpms; mkdir /root/rpms'
for f in "$RPMS"/*.rpm; do r "$T" "cat > /root/rpms/$(basename "$f")" < "$f"; done
RT=900 r "$T" 'cd /root/rpms; sha256sum *.rpm; echo "[installed before]"; rpm -qa "qubes-core-agent*" | sort
L=""; for f in *.rpm; do n=$(rpm -qp --qf "%{NAME}" "$f"); rpm -q "$n" >/dev/null && L="$L ./$f"; done
echo "upgrading:$L"
dnf -y --disablerepo="*" upgrade $L > /root/install.log 2>&1; echo "dnf exit $?"; tail -4 /root/install.log
echo "[installed after]"; rpm -qa "qubes-core-agent*" | sort
echo "[rpm -V, config files and mtimes left out]"; rpm -V $(rpm -qa "qubes-core-agent*") | grep -v "^.......T" | grep -v " c /" | head -5; echo "[end]"
sha256sum /usr/lib/qubes/qubes-setup-dnat-to-ns'
OK=$(r "$T" "rpm -q qubes-core-agent-networking | grep -c '\\.$TAG\\.'")
qvm-shutdown --wait --timeout 300 "$T"
if [ "$OK" = 1 ]; then echo "MKTPL_DONE $T"; else echo "MKTPL_FAILED $T"; fi
