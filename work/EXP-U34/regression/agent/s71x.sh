#!/bin/bash
# L4 lane, PRs QubesOS/qubes-core-agent-linux#710 and #711, live in the lab dom0.
# Chain: e2e-u34-cl -> NET (template under test, IPv6 off) -> e2e-u34-up (plays the uplink / WAN)
# usage: s71x.sh <label> <net-template> <net-name> <710|711>
set -u
source /root/completion-20261212/EXP-U34/agent/lib.sh
LABEL=$1 NT=$2 NET=$3 CASE=$4
BASET=${BASET:-debian-13-xfce}
UP=e2e-u34-up CL=e2e-u34-cl
D=/root/completion-20261212/EXP-U34/agent
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
say "run $LABEL case $CASE: NetVM $NET template $NT"
rpm -q qubes-core-dom0 xen-runtime; xl info | grep -E 'xen_version'
if ! qvm-check -q $UP 2>/dev/null; then qvm-create -q -C AppVM -t $BASET -l red --prop provides_network=True --prop netvm= --prop qrexec_timeout=1800 --prop memory=400 --prop maxmem=400 $UP; fi
if [ "$(qvm-prefs $NET template 2>/dev/null)" != "$NT" ]; then
  qvm-kill $NET >/dev/null 2>&1; qvm-remove -f $NET >/dev/null 2>&1
  qvm-create -q -C AppVM -t $NT -l red --prop provides_network=True --prop netvm=$UP --prop qrexec_timeout=1800 --prop memory=500 --prop maxmem=500 $NET
  qvm-service $NET qubes-firewall on
fi
if ! qvm-check -q $CL 2>/dev/null; then qvm-create -q -C AppVM -t $BASET -l red --prop netvm=$NET --prop qrexec_timeout=1800 --prop memory=400 --prop maxmem=400 $CL; fi
qvm-check -q --running $UP || qvm-start -q $UP || { echo START_FAILED; exit 1; }
qvm-check -q --running $NET || qvm-start -q $NET || { echo START_FAILED; exit 1; }
qvm-prefs $CL netvm $NET
qvm-check -q --running $CL || qvm-start -q $CL || { echo START_FAILED; exit 1; }
echo "ipv6 feature on $NET: '$(qvm-features $NET ipv6 2>/dev/null)' (empty = IPv6 off, the default)"
r $NET 'rpm -q qubes-core-agent-networking nftables conntrack-tools; uname -r; sha256sum /usr/lib/qubes/init/qubes-iptables /etc/qubes/qubes-ipv6.nft /etc/qubes/qubes-ipv6-disabled.nft /usr/lib/qubes/qubes-setup-dnat-to-ns 2>&1'

if [ "$CASE" = 710 ]; then
  say "IPv6 rules loaded in $NET (IPv6 disabled for it)"
  r $NET 'qubesdb-read /qubes-ip6 2>&1; nft list tables; echo "[ip6 base chains and policies]"; nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"'
  say "uplink $UP sends IPv6 Router Advertisements (prefix 2001:db8:f5::/64) to $NET"
  VIF=$(r $UP "ip -o link | grep -o 'vif[0-9]*\.0' | head -5" | tr '\n' ' ')
  echo "uplink vifs: $VIF"
  r $NET 'echo "[eth0 IPv6 before RA]"; ip -6 addr show dev eth0 | grep inet6; ip -6 route show default; echo "(end)"'
  r $UP "cat > /root/ra.py" < $D/ra.py
  for v in $VIF; do r $UP "python3 /root/ra.py $v"; done
  sleep 6
  r $NET 'echo "[eth0 IPv6 after RA]"; ip -6 addr show dev eth0 | grep inet6; echo "[IPv6 default route after RA]"; ip -6 route show default; echo "(end)"'
  say "regression: IPv4 and DNS-DNAT path for the client still work"
  r $CL "ping -c 2 -W 2 $(qvm-prefs $NET visible_gateway) | grep transmitted"
  r $NET 'systemctl is-active qubes-iptables qubes-firewall qubes-network; journalctl -b -u qubes-iptables --no-pager -o cat | tail -3'
fi

if [ "$CASE" = 711 ]; then
  say "set up two upstream DNS servers in $UP: OLD 192.0.2.53, NEW 198.51.100.53"
  r $UP 'ip addr add 192.0.2.53/32 dev lo 2>/dev/null; ip addr add 198.51.100.53/32 dev lo 2>/dev/null
nft flush chain ip qubes custom-input 2>/dev/null
nft add rule ip qubes custom-input udp dport 53 ip daddr 192.0.2.53 counter accept comment \"OLD\"
nft add rule ip qubes custom-input udp dport 53 ip daddr 198.51.100.53 counter accept comment \"NEW\"
pkill -f wan_dns.py; : > /root/dns-server.log'
  r $UP 'cat > /root/wan_dns.py' < $D/wan_dns.py
  r $UP 'nohup python3 /root/wan_dns.py >/dev/null 2>&1 & sleep 1; ss -lun | grep -c ":53 "'
  r $CL 'cat > /root/cli_dns.py' < $D/cli_dns.py
  mark() { r $UP "echo \"\$(date +%s.%N | cut -c1-14) MARK $1\" >> /root/dns-server.log"; }
  show() {
    echo "--- $NET: $1"
    r $NET "resolvectl dns | sed -n 1,2p; nft list chain ip qubes dnat-dns | grep -E 'dnat|drop'; echo '[conntrack udp/53, client socket sport=40053]'; conntrack -L -p udp --dport 53 2>/dev/null | sed -E 's/ (packets|bytes)=[0-9]+//g' | grep 'sport=40053' || echo '(none)'"
  }
  r $NET "conntrack -F 2>/dev/null; printf '# global DNS empty; link DNS on eth0 is used\n' > /etc/resolv.conf; resolvectl dns eth0 192.0.2.53; sleep 1; /usr/lib/qubes/qubes-setup-dnat-to-ns; echo dnat-rc=\$?"
  r $UP ": > /root/dns-server.log"
  show "phase A: DNS = OLD 192.0.2.53"
  mark "A-start OLD"
  r $CL "python3 /root/cli_dns.py 30" > /tmp/l4-cli-$LABEL.txt 2>&1 &
  CLI=$!
  sleep 8
  show "phase A after 8s of client traffic"
  r $NET "resolvectl dns eth0 198.51.100.53; sleep 1; /usr/lib/qubes/qubes-setup-dnat-to-ns; echo dnat-rc=\$?"
  mark "B-start switched to NEW"
  sleep 9
  show "phase B: 9s after switch to NEW 198.51.100.53"
  r $NET "resolvectl dns eth0 ''; sleep 1; /usr/lib/qubes/qubes-setup-dnat-to-ns; echo dnat-rc=\$?"
  mark "C-start switched to drop"
  wait $CLI
  show "phase C: end (dnat-dns in drop mode)"
  mark "end"
  cat /tmp/l4-cli-$LABEL.txt
  echo "--- $UP: client-socket queries received per upstream server per phase"
  r $UP "awk '/MARK/{ph=\$3; print; next} /:40053 /{c[ph\" \"\$2]++} END{for(k in c) print \"count\", k, c[k]}' /root/dns-server.log | sort"
  say "TCP/53: one open TCP connection to 10.139.1.1:53 across the DNS switch"
  r $UP 'nft add rule ip qubes custom-input tcp dport 53 counter accept; cat > /root/tcp53.py <<EOF
import socket, threading
def srv(ip, name):
    s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind((ip, 53)); s.listen(4)
    while True:
        c, a = s.accept()
        def h(c=c, a=a):
            while True:
                d = c.recv(100)
                if not d: break
                open("/root/tcp53.log", "a").write(name + " " + d.decode(errors="replace") + "\n")
        threading.Thread(target=h, daemon=True).start()
for ip, n in (("192.0.2.53", "OLD"), ("198.51.100.53", "NEW")):
    threading.Thread(target=srv, args=(ip, n), daemon=True).start()
threading.Event().wait()
EOF
: > /root/tcp53.log; pkill -f tcp53.py; nohup python3 /root/tcp53.py >/dev/null 2>&1 & true'
  r $NET "resolvectl dns eth0 192.0.2.53; sleep 1; /usr/lib/qubes/qubes-setup-dnat-to-ns; echo dnat-rc=\$?"
  r $CL 'cat > /root/tcp53c.py <<EOF
import socket, time
s = socket.create_connection(("10.139.1.1", 53), timeout=5)
for i in range(24):
    try: s.send(("msg%02d" % i).encode())
    except OSError as e: print("send error", e); break
    time.sleep(0.5)
print("tcp client done")
EOF
nohup python3 /root/tcp53c.py > /root/tcp53c.log 2>&1 & true'
  sleep 4
  r $NET "resolvectl dns eth0 198.51.100.53; sleep 1; /usr/lib/qubes/qubes-setup-dnat-to-ns; echo dnat-rc=\$?"
  sleep 4
  r $NET "resolvectl dns eth0 ''; sleep 1; /usr/lib/qubes/qubes-setup-dnat-to-ns; echo dnat-rc=\$?"
  sleep 6
  r $CL 'cat /root/tcp53c.log'
  r $UP 'echo "[TCP/53 messages received per server: OLD before switch is expected]"; awk "{print \$1}" /root/tcp53.log | sort | uniq -c; tail -2 /root/tcp53.log'
  say "regression: after DNS restored, a fresh DNS query from the client works"
  r $NET "resolvectl dns eth0 192.0.2.53; sleep 1; /usr/lib/qubes/qubes-setup-dnat-to-ns; echo dnat-rc=\$?"
  sleep 31
  r $CL "python3 /root/cli_dns.py 3"
fi
say "end $LABEL $CASE"
