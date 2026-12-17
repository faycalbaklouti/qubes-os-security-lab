#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@"; echo "[rc=$?]"; }
FW=e2e-u54-fw; LIN=e2e-u54-lin; OB=e2e-u54-obsd

say "environment"
run cat /proc/sys/kernel/random/boot_id
run date -u
run xl info free_memory

say "throwaway qubes: a network qube of our own, a Linux reference qube, and the OpenBSD qube (guide step 3)"
run qvm-create --class AppVM --template fedora-44-xfce --label orange $FW
run qvm-prefs $FW provides_network True
run qvm-prefs $FW memory 500
run qvm-prefs $FW maxmem 500
run qvm-prefs $FW netvm sys-firewall
run qvm-prefs $FW qrexec_timeout 900
run qvm-create --class AppVM --template fedora-44-xfce --label red $LIN
run qvm-prefs $LIN memory 400
run qvm-prefs $LIN maxmem 400
run qvm-prefs $LIN netvm $FW
run qvm-prefs $LIN qrexec_timeout 900
run qvm-create --template openbsd-8 --label green $OB
run qvm-prefs $OB memory 2048
run qvm-prefs $OB qrexec_timeout 240
run qvm-prefs $OB netvm $FW
OBIP=$(qvm-prefs $OB ip); LINIP=$(qvm-prefs $LIN ip); FWIP=$(qvm-prefs $FW ip)
echo "addresses: $OB=$OBIP $LIN=$LINIP $FW=$FWIP"
run qvm-start $FW
run qvm-start $LIN
qvm-check -q --running $FW && qvm-check -q --running $LIN || { echo "ABORT: a Linux helper qube did not start (busy lab host)"; echo "B2-RESULT abort-helpers"; exit 1; }

say "record what the OpenBSD qube sends while it boots (counted in our network qube, before forwarding)"
qvm-run -p -u root $FW "nft add table ip u54 && nft add set ip u54 seen '{ type inet_proto . ipv4_addr . inet_service; flags dynamic; size 4096; }' && nft add set ip u54 seenother '{ type inet_proto . ipv4_addr; flags dynamic; size 4096; }' && nft add chain ip u54 pre '{ type filter hook prerouting priority -350; }' && nft add rule ip u54 pre ip saddr $OBIP meta l4proto { tcp, udp } update @seen '{ meta l4proto . ip daddr . th dport counter }' && nft add rule ip u54 pre ip saddr $OBIP meta l4proto != { tcp, udp } update @seenother '{ meta l4proto . ip daddr counter }' && echo counters-armed"; echo "[rc=$?]"
T0=$(date +%s)
run qvm-start $OB
echo "start took $(( $(date +%s) - T0 )) s"
echo "waiting 150 s so that the boot-time services have run"
sleep 150
echo "\$ qvm-run -p -u root $FW 'nft list table ip u54'"
qvm-run -p -u root $FW 'nft list table ip u54'; echo "[rc=$?]"

say "checks inside the OpenBSD app qube"
qvm-run -p -u root $OB 'cat > /root/guest-check.sh' < guest-check.sh; echo "[rc=$?]"
run qvm-run -p -u root $OB 'sh /root/guest-check.sh'
run qvm-run -p $OB 'id; echo HOME=$HOME; doas -n true; echo "doas rc=$?"; ls -la ~ | head -20'

say "can the directly connected network qube open connections into the qube? OpenBSD qube first"
for p in 22 25 6000 8082; do
	echo "\$ (in $FW) connect to $OBIP:$p"
	qvm-run -p -u root $FW "timeout 6 bash -c 'exec 3<>/dev/tcp/$OBIP/$p && echo CONNECTED && (timeout 3 head -c 60 <&3 | tr -cd \"[:print:]\\n\")'; echo \"[rc=\$?]\""
done
echo "\$ (in $OB as user) listen on 8000; (in $FW) connect to $OBIP:8000"
qvm-run -u user $OB 'echo hello-from-openbsd | nc -l 8000 >/dev/null 2>&1 &' ; sleep 3
qvm-run -p -u root $FW "timeout 6 bash -c 'exec 3<>/dev/tcp/$OBIP/8000 && echo CONNECTED && (timeout 3 head -c 60 <&3)'; echo \"[rc=\$?]\""
echo "\$ (in $FW) ping -c 2 $OBIP"
qvm-run -p -u root $FW "ping -c 2 -W 3 $OBIP | tail -3"

say "same test against the Linux reference qube (a listener on 8000 as user)"
qvm-run -u user $LIN 'nohup python3 -m http.server 8000 >/dev/null 2>&1 &' ; sleep 4
qvm-run -p $LIN 'ss -ltn | head -8'
qvm-run -p -u root $FW "timeout 6 bash -c 'exec 3<>/dev/tcp/$LINIP/8000 && echo CONNECTED'; echo \"[rc=\$?]\""
echo "\$ (in $LIN) nft list chain ip qubes input"
qvm-run -p -u root $LIN 'nft list chain ip qubes input'

say "from the Linux qube to the OpenBSD qube through the network qube (Qubes blocks qube-to-qube by default)"
qvm-run -p $LIN "timeout 6 bash -c 'exec 3<>/dev/tcp/$OBIP/22 && echo CONNECTED && (timeout 3 head -c 60 <&3)'; echo \"[rc=\$?]\""

say "outbound from the OpenBSD qube (guide check 5)"
run qvm-run -p $OB 'ping -c 3 <public-ip> | tail -3; ftp -V -o /dev/null https://www.openbsd.org/ && echo https-ok'
say "time (guide check 8)"
echo "dom0: $(date -u +%FT%TZ)"; qvm-run -p $OB 'date -u +%FT%TZ'
echo "B2-RESULT done"
