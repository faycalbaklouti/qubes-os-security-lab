#!/bin/bash
set -u
. /root/lab/lib.sh
T=$1 DEBS=$2 TAG=$3
say "template $T: clone of debian-13-xfce, qubes-core-agent packages upgraded from $DEBS"
qvm-kill "$T" >/dev/null 2>&1; qvm-remove -f "$T" >/dev/null 2>&1
qvm-clone -q debian-13-xfce "$T" || { echo CLONE_FAILED; exit 1; }
qvm-prefs "$T" memory 800; qvm-prefs "$T" maxmem 1200
start "$T" || { echo START_FAILED; exit 1; }
r "$T" 'rm -rf /root/debs; mkdir /root/debs'
for f in "$DEBS"/*.deb; do r "$T" "cat > /root/debs/$(basename "$f")" < "$f"; done
RT=900 r "$T" 'cd /root/debs; sha256sum qubes-core-agent-networking_*.deb; echo "[installed before]"; dpkg-query -W -f="\${Package} \${Version}\n" "qubes-core-agent*" | sort
L=""; for f in *.deb; do n=$(dpkg-deb -f "$f" Package); dpkg-query -W -f="\${Status}" "$n" 2>/dev/null | grep -q "ok installed" && L="$L ./$f"; done
echo "upgrading:$L"
DEBIAN_FRONTEND=noninteractive dpkg -i $L > /root/install.log 2>&1; echo "dpkg -i exit $?"; tail -3 /root/install.log
echo "[installed after]"; dpkg-query -W -f="\${Package} \${Version}\n" "qubes-core-agent*" | sort
echo "[dpkg -V qubes-core-agent-networking]"; dpkg -V qubes-core-agent-networking | head -5; echo "[end]"
sha256sum /usr/lib/qubes/qubes-setup-dnat-to-ns'
OK=$(r "$T" "dpkg-query -W -f='\${Version}' qubes-core-agent-networking | grep -c '$TAG'")
qvm-shutdown --wait --timeout 300 "$T"
if [ "$OK" = 1 ]; then echo "MKTPL_DONE $T"; else echo "MKTPL_FAILED $T"; fi
