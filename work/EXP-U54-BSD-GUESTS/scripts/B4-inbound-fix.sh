#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" < /dev/null; echo "[rc=$?]"; }
FW=e2e-u54-fw; OB=e2e-u54-obsd; LIN=e2e-u54-lin
OBIP=$(qvm-prefs $OB ip); LINIP=$(qvm-prefs $LIN ip)
probe() {
	echo "\$ (in $FW) connect to $1:$2"
	qvm-run -p -u root $FW "timeout 8 bash -c 'exec 3<>/dev/tcp/$1/$2 && echo CONNECTED && { read -t 4 -r line <&3; echo \"first line: \$line\" | tr -cd \"[:print:]\\n\"; }'; echo \"[rc=\$?]\"" < /dev/null
}

say "environment"
run cat /proc/sys/kernel/random/boot_id
run date -u

say "before: stock rules and sshd in the OpenBSD qube, probed from the directly connected network qube"
run qvm-run -p -u root $OB 'pfctl -sr; netstat -ln -f inet | grep LISTEN'
probe $OBIP 22
run qvm-run -p $OB 'nc -l 8000 < /dev/null > /dev/null 2>&1 & sleep 2; netstat -ln -f inet | grep "\.8000 "'
probe $OBIP 8000
echo "\$ (in $FW) ping -c 2 $OBIP"; qvm-run -p -u root $FW "ping -c 2 -W 3 $OBIP | tail -2" < /dev/null

say "the same probe against the Linux qube, with a listener on 8000"
run qvm-run -p $LIN 'python3 -m http.server 8000 > /dev/null 2>&1 & sleep 4; ss -ltn | grep ":8000 "'
probe $LINIP 8000
echo "\$ (in $FW) ping -c 2 $LINIP"; qvm-run -p -u root $FW "ping -c 2 -W 3 $LINIP | tail -2" < /dev/null
run qvm-run -p -u root $LIN 'nft list chain ip qubes input | grep -E "policy|counter packets"'

say "change 1 (running qube only): inbound refused, outbound kept"
run qvm-run -p -u root $OB 'printf "set skip on lo\nblock return\npass out\n" | pfctl -f - && pfctl -sr'
probe $OBIP 22
run qvm-run -p $OB 'nc -l 8001 < /dev/null > /dev/null 2>&1 & sleep 2; netstat -ln -f inet | grep "\.8001 "'
probe $OBIP 8001
echo "\$ (in $FW) ping -c 2 $OBIP"; qvm-run -p -u root $FW "ping -c 2 -W 3 $OBIP | tail -2" < /dev/null

say "what must keep working with the stricter rules"
run qvm-run -p $OB 'ftp -V -o /dev/null https://www.openbsd.org/ && echo https-ok; host -W 3 openbsd.org | head -1; echo qrexec-ok'
run qvm-run -p -u root $OB '/usr/local/sbin/qubes-sync-time; echo "time sync rc=$?"; date -u'
echo "dom0: $(date -u)"

say "change 2 (running qube only): sshd off"
run qvm-run -p -u root $OB 'rcctl stop sshd; netstat -ln -f inet | grep LISTEN; netstat -ln -f inet6 | grep LISTEN'

say "outbound ping from both qubes (lab note: ICMP to the Internet)"
run qvm-run -p $LIN 'ping -c 2 -W 3 <public-ip> | tail -2'
run qvm-run -p $OB 'ping -c 2 -w 3 <public-ip> | tail -2'

say "what the OpenBSD qube has sent since it booted (counters in the network qube)"
run qvm-run -p -u root $FW 'nft list set ip u54 seen; nft list set ip u54 seenother'
run qvm-run -p -u root $OB 'uptime'
echo "B4-RESULT done"
