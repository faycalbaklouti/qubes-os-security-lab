#!/bin/bash
set -u
. "$(dirname "$0")/lib.sh"
ARM=$1
LOG=$D/$ARM/debian
mkdir -p "$LOG"
EV=$LOG/events.log
: > "$EV"
T_ARM=$(now)
ev "arm=$ARM host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) pkg=$(rpm -q qubes-core-dom0)"
qvm-check -q "$FWDEB" || { ev "no Debian net qube on this host"; exit 0; }
qvm-start --skip-if-running "$UP"; qvm-start --skip-if-running "$FW2"; qvm-start --skip-if-running "$FWDEB"
qr "$FWDEB" 'cat /etc/debian_version; dpkg-query -W qubes-core-agent qubes-core-agent-networking nftables; sha256sum /usr/lib/python3/dist-packages/qubesagent/firewall.py; systemctl is-active qubes-firewall' > "$LOG/fwdeb-packages.txt" 2>&1
qvm-start --skip-if-running "$C1"
qvm-prefs "$C1" netvm "$FWDEB"; set_open "$C1"
IP=$(ipof "$C1")
sniff_start "$LOG/arrivals.log"
sleep 3
ev "on the Debian net qube with open rules: $(measure 2)"
qvm-prefs "$C1" netvm "$FW2"
set_strict_host "$C1" allow.example.com
ev "on the other net qube with strict rules: $(wait_strict)"
ev "Debian net qube QubesDB for $IP while away: $(qdbfw "$FWDEB" "$IP")"
flushdns "$FWDEB"
ev "BEGIN D1-switch-back-to-debian-net-qube"
qvm-prefs "$C1" netvm "$FWDEB"; ev "back rc=$?"
sleep 1; chain "$FWDEB" > "$LOG/d1-during.txt"
sleep 5; chain "$FWDEB" > "$LOG/d1-after.txt"
ev "END D1-switch-back-to-debian-net-qube"
check "D2 allowed traffic flows through the Debian net qube afterwards" "ok>0 b77=0 b78=0 syn=0" "$(measure 3)"
sniff_stop
qvm-prefs "$C1" netvm "$FW1"; set_open "$C1"
qvm-shutdown --wait --force "$FWDEB" >/dev/null 2>&1
ev "qubesd journal lines with a traceback or QubesDB error during this run: $(jscan "$T_ARM")"
python3 "$D/count.py" scenarios "$LOG/arrivals.log" "$EV" | tee "$LOG/counts.txt"
echo "DEBIAN-DONE $ARM"
