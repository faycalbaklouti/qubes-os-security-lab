#!/bin/bash
# Lane UNBLOCK-VNC, dom0 side of one live run. Usage: run-phase.sh stock|patched
# Boots e2e-vnc-gui (sys-gui-vnc settings, NetVM e2e-vnc-net attached) fresh, then checks
#  1. what x11vnc listens on,
#  2. a TCP connect from the NetVM, first with the qube's input firewall as shipped, then with
#     tcp/5900 opened the way the port-forwarding section of the firewall doc does,
#  3. qvm-connect-tcp 5900:e2e-vnc-gui:5900 in e2e-vnc-cli plus an RFB client that saves the full screen.
set -u
L="$1"
G=e2e-vnc-gui; N=e2e-vnc-net; C=e2e-vnc-cli
P=/root/e2e/unblock-vnc
say() { echo; echo "### [$L] $* ($(date -u +%FT%TZ))"; }
root() { local q="$1"; shift; qvm-run -q -p -u root "$q" "$@"; }

say "dom0 $(hostname): boot_id $(cat /proc/sys/kernel/random/boot_id), kernel $(uname -r), Xen $(xl info | awk '/^xen_version/{print $3}')"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-gui-dom0
say "dom0: fresh boot of $G"
qvm-shutdown --wait "$G"
qvm-start "$G"
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE,NETVM,IP | grep e2e-vnc
for k in netvm guivm audiovm maxmem label; do echo "$G $k=$(qvm-prefs "$G" "$k")"; done
qvm-service "$G"
echo "dom0 /etc/qubes/policy.d/30-e2e-vnc.policy: $(cat /etc/qubes/policy.d/30-e2e-vnc.policy)"
root "$G" 'bash -s' < "$P/gui-wait.sh"
say "$G: packages, SELinux, script, x11vnc process"
root "$G" 'bash -s' < "$P/gui-info.sh"
say "$G: ss -ltnp 'sport = :5900'"
root "$G" "ss -ltnp 'sport = :5900'"
GIP=$(qvm-prefs "$G" ip)
for q in "$N" "$C"; do root "$q" 'cat > /tmp/rfb_probe.py' < "$P/rfb_probe.py"; done
say "peer: $N (the NetVM of $G) -> $GIP:5900, input firewall of $G as shipped"
root "$G" "nft list chain ip qubes input | grep -E 'policy|^[[:space:]]+counter'"
root "$N" "python3 /tmp/rfb_probe.py $GIP 5900"
root "$G" "nft list chain ip qubes input | grep -E 'policy|^[[:space:]]+counter'"
say "$G: open tcp/5900 in its own firewall (firewall doc, port forwarding, rule for the destination qube)"
root "$G" "nft add rule qubes custom-input tcp dport 5900 ip daddr $GIP ct state new,established,related counter accept && nft list chain ip qubes custom-input"
say "peer: $N -> $GIP:5900, tcp/5900 open in $G"
root "$N" "python3 /tmp/rfb_probe.py $GIP 5900"
root "$G" "nft list chain ip qubes custom-input; nft flush chain ip qubes custom-input; echo custom-input flushed"
say "client: $C runs qvm-connect-tcp 5900:$G:5900, then an RFB client on 127.0.0.1:5900 saves the full screen"
qvm-run -q -p "$C" "bash -s $L $G" < "$P/cli-connect.sh"
qvm-run -q -p "$C" "cat /tmp/vnc-$L.png" > "$P/vnc-$L.png"
sha256sum "$P/vnc-$L.png"; file "$P/vnc-$L.png" || true
say "$G: x11vnc connection log and SELinux denials this boot"
root "$G" 'bash -s' < "$P/gui-log.sh"
say "end of run"
