#!/bin/bash
set -u
UP=e2e-u34-up FW=e2e-u34-fws CL=e2e-u34-cl
L=/root/completion-20261212/EXP-U34/logs/diag-704-c.log
exec > >(tee "$L") 2>&1
echo "== $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qvm-create -q -C AppVM -t debian-13-xfce -l red --prop provides_network=True --prop netvm= --prop qrexec_timeout=1800 --prop memory=400 --prop maxmem=400 $UP
qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop provides_network=True --prop netvm=$UP --prop qrexec_timeout=1800 --prop memory=500 --prop maxmem=500 $FW
qvm-service $FW qubes-firewall on
qvm-create -q -C AppVM -t debian-13-xfce -l red --prop netvm=$FW --prop qrexec_timeout=1800 --prop memory=400 --prop maxmem=400 $CL
qvm-start -q $UP; qvm-start -q $FW; qvm-start -q $CL
UPIP=$(qvm-prefs $FW visible_gateway); CLIP=$(qvm-prefs $CL ip)
echo "UPIP=$UPIP CLIP=$CLIP"

qvm-run -p -u root $UP 'nft insert rule ip qubes custom-input tcp dport 18080 accept; cat > /tmp/s.py << "EOF"
import socket, threading
def h(c):
    while c.recv(4096): pass
    c.close()
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
s.bind(("0.0.0.0",18080)); s.listen(16)
while True:
    c,a=s.accept(); threading.Thread(target=h,args=(c,),daemon=True).start()
EOF
nohup python3 /tmp/s.py >/dev/null 2>&1 &
sleep 1; ss -ltn | grep 18080'

qvm-run -p -u root $CL "cat > /tmp/probe.py << EOF
import socket
try:
    s = socket.create_connection(('$UPIP', 18080), timeout=4)
    print('OPENED sport', s.getsockname()[1])
    s.close()
except Exception as e:
    print('BLOCKED', type(e).__name__, e)
EOF
cat > /tmp/hold.py << EOF
import socket, time
s = socket.create_connection(('$UPIP', 18080), timeout=5)
print('HOLD sport', s.getsockname()[1], flush=True)
end = time.time() + 40; n = 0; err = None
while time.time() < end:
    try: s.send(b'x'*100); n += 1
    except Exception as e: err = e; break
    time.sleep(0.5)
print('HOLD done sends', n, 'err', err, flush=True)
EOF
"

echo "=== 1. BEFORE TIGHTEN (no active flow) ==="
qvm-firewall $CL reset >/dev/null; sleep 2
qvm-run -p -u root $CL 'python3 /tmp/probe.py'

echo "=== 2. START LONG FLOW + PING ==="
qvm-run -p -u root $CL "nohup python3 /tmp/hold.py > /tmp/hold.log 2>&1 & nohup ping -D -i 0.5 -w 40 $UPIP > /tmp/ping.log 2>&1 & sleep 2; cat /tmp/hold.log"
sleep 4
qvm-run -p -u root $FW 'echo "[conntrack before]"; conntrack -L 2>/dev/null | grep -E "18080|icmp" | head -5'

echo "=== 3. TIGHTEN ==="
qvm-firewall $CL add --before 0 action=drop proto=icmp
qvm-firewall $CL add --before 0 action=drop proto=tcp dstports=2000-20000
qvm-firewall $CL list
sleep 5

echo "=== 4. INSPECT FW RIGHT AFTER TIGHTEN ==="
qvm-run -p -u root $FW 'echo "[qdb]"; qubesdb-multiread /qubes-firewall/; echo "[handled]"; qubesdb-multiread /qubes-firewall-handled/; echo "[nft qubes-firewall]"; nft -a list table ip qubes-firewall; echo "[conntrack after]"; conntrack -L 2>/dev/null | grep -E "18080|icmp" | head -5; echo "[journal]"; journalctl -u qubes-firewall -b --no-pager -o cat | tail -15'

echo "=== 5. PROBE NEW TCP + NEW PING AFTER TIGHTEN ==="
qvm-run -p -u root $CL "python3 /tmp/probe.py; ping -c 2 -W 2 $UPIP | tail -2"

echo "=== 6. CHECK COUNTERS + RULE MATCH ==="
CHAIN="qbs-${CLIP//./-}"
qvm-run -p -u root $FW "nft -a list chain ip qubes-firewall $CHAIN 2>&1; nft list table inet qubes-nat-accel"

echo "=== 7. WAIT 20s AND RE-CHECK ==="
sleep 20
qvm-run -p -u root $CL 'cat /tmp/hold.log; tail -2 /tmp/ping.log; python3 /tmp/probe.py'

echo "=== CLEANUP ==="
for vm in $CL $FW $UP; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
echo "DIAG_C_DONE $(date -u +%FT%TZ) leftover=$(qvm-ls --raw-list | grep -c e2e-u34)"
