#!/bin/bash
# L4 lane, PR QubesOS/qubes-core-agent-linux#704, live in the nested lab dom0.
# Chain: e2e-u34-cl -> e2e-u34-fw (runs qubes-firewall, template under test) -> e2e-u34-up (server)
# usage: s704.sh <label> <fw-template> <fw-name>
set -u
source /root/completion-20261212/EXP-U34/agent/lib.sh
LABEL=$1 FWT=$2 FW=$3
BASET=${BASET:-debian-13-xfce}
UP=e2e-u34-up CL=e2e-u34-cl
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }

say "run $LABEL: fw $FW template $FWT"
rpm -q qubes-core-dom0 xen-runtime; xl info | grep -E 'xen_version'; uname -r
if ! qvm-check -q $UP 2>/dev/null; then qvm-create -q -C AppVM -t $BASET -l red --prop provides_network=True --prop netvm= --prop qrexec_timeout=1800 --prop memory=400 --prop maxmem=400 $UP; fi
if [ "$(qvm-prefs $FW template 2>/dev/null)" != "$FWT" ]; then
  qvm-kill $FW >/dev/null 2>&1; qvm-remove -f $FW >/dev/null 2>&1
  qvm-create -q -C AppVM -t $FWT -l red --prop provides_network=True --prop netvm=$UP --prop qrexec_timeout=1800 --prop memory=500 --prop maxmem=500 $FW
  qvm-service $FW qubes-firewall on
fi
if ! qvm-check -q $CL 2>/dev/null; then qvm-create -q -C AppVM -t $BASET -l red --prop netvm=$FW --prop qrexec_timeout=1800 --prop memory=400 --prop maxmem=400 $CL; fi
qvm-check -q --running $UP || qvm-start -q $UP || { echo START_FAILED; exit 1; }
qvm-check -q --running $FW || qvm-start -q $FW || { echo START_FAILED; exit 1; }
qvm-prefs $CL netvm $FW
qvm-check -q --running $CL || qvm-start -q $CL || { echo START_FAILED; exit 1; }
r $UP 'pkill -f /root/srv.py; nft flush chain ip qubes custom-input' >/dev/null 2>&1
r $FW 'nft delete table inet e2el4' >/dev/null 2>&1
r $CL 'pkill -f /root/cl.py; pkill ping' >/dev/null 2>&1
UPIP=$(qvm-prefs $FW visible_gateway); echo "server (e2e-u34-up as seen by fw) ip: $UPIP; client ip $(qvm-prefs $CL ip)"
CLIP=$(qvm-prefs $CL ip)
say "fw package and file under test"
r $FW 'rpm -q qubes-core-agent qubes-core-agent-networking conntrack-tools nftables; uname -r; sha256sum /usr/lib/python3*/site-packages/qubesagent/firewall.py; systemctl is-active qubes-firewall'

# server in e2e-u34-up: counts bytes per client connection, logs each second
r $UP 'rm -f /root/srv.events; nft insert rule ip qubes custom-input tcp dport 18080 accept; cat > /root/srv.py <<EOF
import socket, threading, time, sys
tot = {"b": 0}
def h(c):
    while True:
        d = c.recv(4096)
        if not d: break
        tot["b"] += len(d)
        open("/root/srv.events", "a").write("%.3f %d\n" % (time.time(), len(d)))
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("0.0.0.0", 18080)); s.listen(8)
def acc():
    while True:
        c, a = s.accept(); threading.Thread(target=h, args=(c,), daemon=True).start()
threading.Thread(target=acc, daemon=True).start()
while True:
    open("/root/srv.count", "w").write(str(tot["b"])); time.sleep(0.5)
EOF
nohup python3 /root/srv.py >/dev/null 2>&1 &
sleep 1; ss -ltn | grep 18080'

# counters on what leaves fw towards the server
r $FW 'nft add table inet e2el4; nft add counter inet e2el4 c18080; nft add counter inet e2el4 cicmp; nft add chain inet e2el4 post "{ type filter hook postrouting priority 300; policy accept; }"; nft add rule inet e2el4 post oifname eth0 tcp dport 18080 counter name c18080; nft add rule inet e2el4 post oifname eth0 icmp type echo-request counter name cicmp; nft list table inet e2el4 | grep -c counter'
cnt() { r $FW "nft list counter inet e2el4 $1" | sed -n 's/.*packets \([0-9]*\).*/\1/p'; }
srvb() { r $UP 'cat /root/srv.count'; }

qvm-firewall $CL reset >/dev/null
say "rules before (default: accept all)"
qvm-firewall $CL list

# client: one long TCP connection sending 100 bytes every 0.5 s, plus ping every 0.5 s, 45 s
r $CL "cat > /root/cl.py <<EOF
import socket, time
s = socket.create_connection(('$UPIP', 18080), timeout=5)
print('connected sport', s.getsockname()[1], flush=True)
end = time.time() + 45; n = 0; err = None
while time.time() < end:
    try:
        s.send(b'x' * 100); n += 1
    except OSError as e:
        err = e; break
    time.sleep(0.5)
print('sends', n, 'error', err, flush=True)
EOF
nohup python3 /root/cl.py > /root/cl.log 2>&1 &
nohup ping -D -i 0.5 -w 45 $UPIP > /root/ping.log 2>&1 &
sleep 1; cat /root/cl.log"
sleep 8
say "phase 1: before tightening (8 s)"
echo "server bytes: $(srvb)  fw out tcp/18080 pkts: $(cnt c18080)  fw out icmp pkts: $(cnt cicmp)"
r $FW 'conntrack -L 2>/dev/null | grep -E "dport=18080|icmp" | grep -v "^$" | head -4'

say "tighten: drop tcp 2000-20000 and drop icmp, at the top of the list"
TT=$(date +%s.%N | cut -c1-14); echo "tighten time (epoch): $TT"
qvm-firewall $CL add --before 0 action=drop proto=icmp
qvm-firewall $CL add --before 0 action=drop proto=tcp dstports=2000-20000
qvm-firewall $CL list
sleep 4
B1=$(srvb); T1=$(cnt c18080); I1=$(cnt cicmp)
r $FW 'journalctl -u qubes-firewall --since "-30s" --no-pager -o cat | tail -5'
sleep 15
B2=$(srvb); T2=$(cnt c18080); I2=$(cnt cicmp)
say "phase 2: 15 s window starting 4 s after tightening"
echo "server bytes received in window: $((B2 - B1))"
echo "tcp/18080 packets leaving fw in window: $((T2 - T1))"
echo "icmp echo-requests leaving fw in window: $((I2 - I1))"
r $FW 'echo "[conntrack in fw for the old flows]"; conntrack -L 2>/dev/null | grep -E "dport=18080|icmp" | head -4; echo "(end)"'

say "new connection after tightening (expect refused/timeout on both stock and patched)"
r $FW "echo [qdb]; qubesdb-multiread /qubes-firewall/; echo [handled]; qubesdb-multiread /qubes-firewall-handled/; echo [nft]; nft list chain ip qubes-firewall qbs-${CLIP//./-} 2>&1 || nft list table ip qubes-firewall"
r $CL "timeout 6 python3 -c \"import socket; socket.create_connection(('$UPIP', 18080), timeout=4); print('NEW CONNECTION OPENED')\" 2>&1 | tail -1"

say "regression: reset rules -> a new connection works again"
RS=$(date +%s.%N | cut -c1-14); echo "reset time (epoch): $RS"
qvm-firewall $CL reset >/dev/null; sleep 3
r $CL "timeout 6 python3 -c \"import socket; c=socket.create_connection(('$UPIP', 18080), timeout=4); c.send(b'ok'); print('NEW CONNECTION OPENED')\" 2>&1 | tail -1; ping -c 2 -W 2 $UPIP | grep 'packets transmitted'"
sleep 20
say "after the rules were tightened: from $TT + 5 s to the reset at $RS"
T5=$(python3 -c "print($TT + 5)")
r $UP "awk -v t=$T5 -v e=$RS '\$1 > t && \$1 < e {n++; b += \$2} END {print \"server: receives between tighten+5s and reset:\", n+0, \"bytes:\", b+0}' /root/srv.events"
r $CL "awk -v t=$T5 -v e=$RS -F'[][]' '/bytes from/ && \$2 > t && \$2 < e {n++} END {print \"client: ping replies between tighten+5s and reset:\", n+0}' /root/ping.log"
say "client side results"
r $CL 'cat /root/cl.log; tail -2 /root/ping.log'
r $FW 'systemctl is-active qubes-firewall; journalctl -u qubes-firewall -b --no-pager -o cat | grep -iE "error|traceback" | head -5; echo "(journal errors end)"'
qvm-firewall $CL reset >/dev/null
say "end $LABEL"
