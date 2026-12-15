#!/bin/bash
# L4 lane, PR QubesOS/qubes-core-agent-linux#706 (qvm-connect-tcp buffer size).
# Client qube on the template under test runs the real qvm-connect-tcp; server qube runs a
# TCP sink/source on 127.0.0.1:5001 reached through qubes.ConnectTCP. 256 MiB transfers,
# sha256 checked on both ends, 3 runs per direction.
# usage: s706.sh <label> <client-template>
set -u
source /root/completion-20261212/L4/lib.sh
RT=600
LABEL=$1 T=$2
SRV=e2e-l4-ts CLI=e2e-l4-tc POL=/etc/qubes/policy.d/30-e2e-l4-connecttcp.policy
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
say "run $LABEL: client template $T"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 xen-runtime; xl info | grep xen_version
for vm in $CLI $SRV; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= --prop qrexec_timeout=1800 --prop memory=600 --prop maxmem=600 --prop vcpus=2 $SRV
qvm-create -q -C AppVM -t $T -l red --prop netvm= --prop qrexec_timeout=1800 --prop memory=600 --prop maxmem=600 --prop vcpus=2 $CLI
echo "qubes.ConnectTCP +5001 $CLI $SRV allow" > $POL
qvm-start -q $SRV && qvm-start -q $CLI || { echo START_FAILED; rm -f $POL; exit 1; }
r $CLI 'rpm -q qubes-core-agent-networking qubes-core-qrexec-vm socat; sha256sum /usr/bin/qvm-connect-tcp; echo "gntalloc limit: $(cat /sys/module/xen_gntalloc/parameters/limit)"'
r $SRV 'cat > /root/srv.py <<EOF
import socket, hashlib, sys, time
mode = sys.argv[1]; size = 256 << 20
blk = hashlib.sha256(b"l4").digest() * 32768  # 1 MiB pattern
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(("127.0.0.1", 5001)); s.listen(1)
c, _ = s.accept(); h = hashlib.sha256(); n = 0
if mode == "sink":
    while True:
        d = c.recv(1 << 20)
        if not d: break
        h.update(d); n += len(d)
else:
    for i in range(size >> 20):
        b = bytes([i & 255]) + blk[1:]; c.sendall(b); h.update(b); n += len(b)
    c.close()
print("server", mode, n, h.hexdigest(), flush=True)
EOF
echo ok'
r $CLI 'cat > /root/cli.py <<EOF
import socket, hashlib, sys, time
mode = sys.argv[1]; size = 256 << 20
blk = hashlib.sha256(b"l4").digest() * 32768
c = socket.create_connection(("127.0.0.1", 5001)); h = hashlib.sha256(); n = 0; t = time.time()
if mode == "send":
    for i in range(size >> 20):
        b = bytes([i & 255]) + blk[1:]; c.sendall(b); h.update(b); n += len(b)
    c.shutdown(socket.SHUT_WR); c.recv(1)
else:
    while True:
        d = c.recv(1 << 20)
        if not d: break
        h.update(d); n += len(d)
dt = time.time() - t
print("client %s %d bytes %.1f Mbit/s sha %s" % (mode, n, n * 8 / dt / 1e6, h.hexdigest()), flush=True)
EOF
pkill -f "socat TCP-LISTEN:5001"; qvm-connect-tcp 5001:'$SRV':5001 2>&1 | head -1; sleep 2; echo "[socat command line]"; pgrep -af "socat TCP-LISTEN:5001" | sed "s/^[0-9]* //"'
for dir in send recv; do
  smode=sink; [ $dir = recv ] && smode=source
  for i in 1 2 3; do
    r $SRV "nohup python3 /root/srv.py $smode > /root/srv.out 2>&1 & true" ; sleep 2
    say "$dir run $i"
    r $CLI "python3 /root/cli.py $dir; ps -eo args | grep -c '[q]rexec-client-vm.*buffer-size=262144' | sed 's/^/client processes with --buffer-size=262144 during run (0 after close): /'"
    sleep 1; r $SRV 'cat /root/srv.out'
  done
done
say "regression: gntalloc limit 1024 (headless qube) -> default buffers"
r $CLI 'pkill -f "socat TCP-LISTEN:5001"; cat /sys/module/xen_gntalloc/parameters/limit > /root/limit.orig; echo 1024 > /sys/module/xen_gntalloc/parameters/limit; echo "limit now $(cat /sys/module/xen_gntalloc/parameters/limit)"; qvm-connect-tcp 5001:'$SRV':5001 >/dev/null 2>&1; sleep 2; pgrep -af "socat TCP-LISTEN:5001" | sed "s/^[0-9]* //"'
r $SRV "nohup python3 /root/srv.py sink > /root/srv.out 2>&1 & true"; sleep 2
r $CLI 'python3 /root/cli.py send'; sleep 1; r $SRV 'cat /root/srv.out'
r $CLI 'cat /root/limit.orig > /sys/module/xen_gntalloc/parameters/limit'
rm -f $POL
for vm in $CLI $SRV; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
say "end $LABEL"
