#!/bin/bash
# dom0 test phase for x11vnc bind test. Usage: phase.sh LABEL
L="$1"
G=e2e-vnc-gui; N=e2e-vnc-net; C=e2e-vnc-cli
P=/root/e2e/unblock-vnc
say() { echo; echo "### $*"; }
say "[$L] dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-ls --raw-data --fields NAME,STATE,NETVM,IP,TEMPLATE | grep e2e-vnc
for q in $G $N $C; do qvm-run -q -p --pass-io -u root $q 'cat > /tmp/rfb_probe.py' < $P/rfb_probe.py; done
say "[$L] $G: package, script line, lightdm, SELinux"
qvm-run -p -u root $G 'rpm -q qubes-gui-vnc x11vnc lightdm qubes-gui-agent; getenforce; systemctl is-active lightdm; grep -n "OPTIONS_VNC=" /usr/bin/qubes-run-x11vnc; ps -eo pid,label,args | grep "[x]11vnc"'
say "[$L] $G: ss -ltnp sport 5900"
qvm-run -p -u root $G 'ss -ltnp "sport = :5900"'
GIP=$(qvm-prefs $G ip)
say "[$L] peer $N -> $GIP:5900 (guest input firewall unchanged)"
qvm-run -p $N "python3 /tmp/rfb_probe.py $GIP 5900"
say "[$L] $G: open tcp/5900 on eth0 the way the port-forwarding docs do (nft custom-input)"
qvm-run -p -u root $G 'nft add rule ip qubes custom-input tcp dport 5900 ct state new counter accept; nft list chain ip qubes custom-input'
say "[$L] peer $N -> $GIP:5900 (port opened in guest firewall)"
qvm-run -p $N "python3 /tmp/rfb_probe.py $GIP 5900"
qvm-run -p -u root $G 'nft flush chain ip qubes custom-input'
say "[$L] $C: qvm-connect-tcp 5900:$G:5900 then RFB handshake + full-frame grab"
qvm-run -p $C "(qvm-connect-tcp 5900:$G:5900 >/tmp/ct.log 2>&1 &); sleep 2; ss -ltnp 'sport = :5900'; python3 /tmp/rfb_probe.py 127.0.0.1 5900 /tmp/vnc-$L.png; pkill -f 'socat.*5900' || true"
qvm-run -p $C "cat /tmp/vnc-$L.png" > $P/vnc-$L.png
ls -l $P/vnc-$L.png; sha256sum $P/vnc-$L.png
say "[$L] $G: x11vnc journal (connections)"
qvm-run -p -u root $G 'journalctl -b -u lightdm --no-pager | grep -E "Got connection|connection from|client_count|Listening|IPv6|localhost" | tail -20'
