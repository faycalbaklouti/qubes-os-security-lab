#!/bin/bash
# Live test for QubesOS/qubes-core-agent-linux#704 in a Qubes OS 4.3.2 dom0.
# Chain: client -> firewall qube under test (runs qubes-firewall, template of the arm) -> server qube.
# usage: rv3-704.sh <label> <fw-template> <first 8 hex digits of the expected firewall.py sha256>
set -u
LABEL=$1 FWT=$2 EXPECT=$3
D=/root/e2e/rv3cal
UP=e2e-rv3cal-up CL=e2e-rv3cal-cl FW=e2e-rv3cal-fw
BASET=fedora-44-xfce
ts() { date -u +%FT%TZ; }
now() { date +%s.%N | cut -c1-14; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
r() { local vm=$1; shift; timeout 300 qvm-run -q -p --no-gui -u root "$vm" "$*"; }

say "run $LABEL: firewall qube template $FWT"
rpm -q qubes-core-dom0 xen-runtime; xl info | grep -E '^xen_version'; echo "KSM run=$(cat /sys/kernel/mm/ksm/run)"
qvm-check -q $UP 2>/dev/null || qvm-create -q -C AppVM -t $BASET -l red --prop provides_network=True --prop netvm= --prop memory=400 --prop maxmem=400 $UP
qvm-check -q $CL 2>/dev/null || qvm-create -q -C AppVM -t $BASET -l red --prop netvm= --prop memory=400 --prop maxmem=400 $CL
qvm-shutdown -q --wait --timeout 120 $CL 2>/dev/null
qvm-prefs $CL netvm ''
qvm-shutdown -q --wait --timeout 120 $FW 2>/dev/null; qvm-kill $FW >/dev/null 2>&1; qvm-remove -f $FW >/dev/null 2>&1
qvm-check -q $FW 2>/dev/null && { echo "FW_NOT_REMOVED $FW"; exit 1; }
qvm-create -q -C AppVM -t $FWT -l red --prop provides_network=True --prop netvm=$UP --prop memory=500 --prop maxmem=500 $FW
qvm-service $FW qubes-firewall on
qvm-prefs $CL netvm $FW
for vm in $UP $FW $CL; do qvm-check -q --running $vm || qvm-start -q $vm || { echo START_FAILED $vm; exit 1; }; done
UPIP=$(qvm-prefs $FW visible_gateway); echo "server ip (as seen by the firewall qube): $UPIP; client ip: $(qvm-prefs $CL ip)"

say "firewall qube: package and file under test"
r $FW 'rpm -q qubes-core-agent conntrack-tools 2>/dev/null || dpkg-query -W qubes-core-agent-networking conntrack; cat /etc/os-release | grep ^PRETTY; f=$(ls /usr/lib/python3*/site-packages/qubesagent/firewall.py /usr/lib/python3/dist-packages/qubesagent/firewall.py 2>/dev/null | head -1); sha256sum $f; systemctl is-active qubes-firewall' | tee /tmp/rv3-fw-info.txt
grep -q "^$EXPECT" /tmp/rv3-fw-info.txt || { echo "FILE_MISMATCH: firewall.py is not the expected $EXPECT"; exit 1; }

r $UP 'pkill -f /root/srv.py; nft insert rule ip qubes custom-input tcp dport { 18080, 30000 } accept 2>/dev/null; rm -f /root/srv-*.events; cat > /root/srv.py <<EOF
import socket, threading, time
def h(c, port):
    with open("/root/srv-%d.events" % port, "a", buffering=1) as log:
        while True:
            d = c.recv(4096)
            if not d:
                break
            log.write("%.3f %d\n" % (time.time(), len(d)))
def serve(port):
    s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(("0.0.0.0", port)); s.listen(8)
    while True:
        c, a = s.accept(); threading.Thread(target=h, args=(c, port), daemon=True).start()
for p in (18080, 30000):
    threading.Thread(target=serve, args=(p,), daemon=True).start()
while True:
    time.sleep(60)
EOF
nohup python3 /root/srv.py >/dev/null 2>&1 &
sleep 1; ss -ltn | grep -cE ":(18080|30000) "'

qvm-firewall $CL reset >/dev/null
r $CL "pkill -f /root/cl.py; pkill ping; cat > /root/cl.py <<EOF
import socket, threading, time
def run(port):
    s = socket.create_connection(('$UPIP', port), timeout=5)
    print('connected', port, 'sport', s.getsockname()[1], flush=True)
    end = time.time() + 170; n = 0; err = None
    while time.time() < end:
        try:
            s.send(b'x' * 100); n += 1
        except OSError as e:
            err = e; break
        time.sleep(0.2)
    print('port', port, 'sends', n, 'error', err, flush=True)
ts = [threading.Thread(target=run, args=(p,)) for p in (18080, 30000)]
[t.start() for t in ts]; [t.join() for t in ts]
EOF
nohup python3 /root/cl.py > /root/cl.log 2>&1 &
nohup ping -D -i 0.2 -w 100 $UPIP > /root/ping1.log 2>&1 &
sleep 2; cat /root/cl.log"

ct() { r $FW 'conntrack -L 2>/dev/null | grep -E "dport=(18080|30000) |^icmp" | sed -E "s/ +/ /g" | cut -d" " -f1,4-9 | sort'; }
window() { # window <epoch of the change> <ping log>: from 4 s to 14 s after the change
  local t0=$1 p=$2
  r $UP "for port in 18080 30000; do awk -v a=$(python3 -c "print($t0 + 4)") -v b=$(python3 -c "print($t0 + 14)") -v port=\$port '\$1 > a && \$1 < b {n++; s += \$2} END {print \"server bytes on the old connection to port \" port \": \" s+0}' /root/srv-\$port.events; done"
  r $CL "awk -v a=$(python3 -c "print($t0 + 4)") -v b=$(python3 -c "print($t0 + 14)") -F'[][]' '/bytes from/ && \$2 > a && \$2 < b {n++} END {print \"ping replies ($p): \" n+0}' /root/$p.log"
}
sleep 6
say "before any change (rules: accept)"; qvm-firewall $CL list; ct

say "step 1: drop tcp 2000-20000 and drop icmp type 13 (ping uses type 8)"
T1=$(now)
qvm-firewall $CL add --before 0 action=drop proto=icmp icmptype=13
qvm-firewall $CL add --before 0 action=drop proto=tcp dstports=2000-20000
qvm-firewall $CL list; sleep 15
window $T1 ping1; echo "[conntrack in the firewall qube]"; ct

say "step 2: drop icmp type 8 instead of type 13"
T2=$(now)
qvm-firewall $CL del --rule-no 1
qvm-firewall $CL add --before 1 action=drop proto=icmp icmptype=8
qvm-firewall $CL list; sleep 15
window $T2 ping1; echo "[conntrack in the firewall qube]"; ct

say "step 3: reset, a new ping, then drop all icmp"
qvm-firewall $CL reset >/dev/null
r $CL "pkill ping; nohup ping -D -i 0.2 -w 60 $UPIP > /root/ping2.log 2>&1 & sleep 5; grep -c 'bytes from' /root/ping2.log"
T3=$(now)
qvm-firewall $CL add --before 0 action=drop proto=icmp
qvm-firewall $CL list; sleep 15
window $T3 ping2; echo "[conntrack in the firewall qube]"; ct

say "step 4: reset, then new connections"
qvm-firewall $CL reset >/dev/null; T4=$(now); sleep 3
r $CL "timeout 8 python3 -c \"import socket; c = socket.create_connection(('$UPIP', 18080), timeout=5); c.send(b'new'); print('new connection to 18080 opened')\" 2>&1 | tail -1; ping -c 3 -W 2 $UPIP | grep 'packets transmitted'"
sleep 12
window $T4 ping2

say "client and firewall qube at the end"
r $CL 'pkill ping; cat /root/cl.log'
r $FW 'systemctl is-active qubes-firewall; journalctl -u qubes-firewall -b --no-pager -o cat | grep -iE "error|traceback" | head -5; echo "(qubes-firewall journal errors end)"'
qvm-firewall $CL reset >/dev/null
say "end $LABEL"
