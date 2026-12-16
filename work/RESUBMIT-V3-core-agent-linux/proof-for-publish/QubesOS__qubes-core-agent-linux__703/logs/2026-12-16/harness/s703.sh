#!/bin/bash
# L4 lane: PRs QubesOS/qubes-core-agent-linux#703 (qubes.ConnectUDP + qvm-connect-udp) and
# QubesOS/qubes-core-admin#997 (default deny for qubes.ConnectUDP in 90-default.policy).
# Client e2e-l4-uc (no NetVM) and server e2e-l4-us (NetVM sys-firewall, relays 127.0.0.1:53 to
# the qube's real DNS), both on the template with the #703 agent RPMs.
# usage: s703.sh <label> <template>     (dom0 policy state is whatever is installed: run with
#        stock or #997 qubes-core-dom0)
set -u
source /root/e2e/RV3CAL703/lib.sh
LABEL=$1 T=$2
C=e2e-rv3cal703-uc S=e2e-rv3cal703-us
P30=/etc/qubes/policy.d/30-e2e-rv3cal703-udp.policy P95=/etc/qubes/policy.d/95-e2e-rv3cal703-wildcard.policy
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
say "run $LABEL: template $T"; echo "host boot_id $(cat /proc/sys/kernel/random/boot_id); KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0; xl info | grep xen_version
grep -n "ConnectUDP\|ConnectTCP" /etc/qubes/policy.d/90-default.policy
rm -f $P30 $P95
if ! qvm-check -q --running $S 2>/dev/null || ! qvm-check -q --running $C 2>/dev/null; then
  for vm in $C $S; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
  qvm-create -q -C AppVM -t $T -l red --prop netvm=${SNET-sys-firewall} --prop qrexec_timeout=1800 --prop memory=500 --prop maxmem=500 $S
  qvm-create -q -C AppVM -t $T -l red --prop netvm= --prop qrexec_timeout=1800 --prop memory=500 --prop maxmem=500 $C
  qvm-start -q $S && qvm-start -q $C || { echo START_FAILED; exit 1; }
fi
r $C 'rpm -q qubes-core-agent qubes-core-agent-networking qubes-core-qrexec-vm; ls -l /usr/bin/qvm-connect-udp /etc/qubes-rpc/qubes.ConnectUDP; sha256sum /usr/bin/qvm-connect-udp /usr/lib/qubes/connect-udp-service; ip -br a | grep -v "^lo"; echo "(client has no NetVM)"'
if [ -n "${LOCALDNS:-}" ]; then
  # no uplink on this host: a minimal DNS responder on 127.0.0.1:53 in the server qube (A 192.0.2.80 for any name)
  r $S 'cat > /root/dns.py <<EOF
import socket
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(("127.0.0.1", 53))
while True:
    q, a = s.recvfrom(4096)
    r = q[:2] + b"\\x81\\x80" + q[4:6] + b"\\x00\\x01\\x00\\x00\\x00\\x00" + q[12:] + b"\\xc0\\x0c\\x00\\x01\\x00\\x01\\x00\\x00\\x00\\x3c\\x00\\x04" + bytes([192, 0, 2, 80])
    s.sendto(r, a)
EOF
pkill -f /root/dns.py; nohup python3 /root/dns.py >/dev/null 2>&1 & sleep 1; ss -lun | grep "127.0.0.1:53 "'
else
  r $S 'pkill -f "UDP4-LISTEN:53"; nohup socat UDP4-RECVFROM:53,bind=127.0.0.1,fork UDP4-SENDTO:10.139.1.1:53 >/dev/null 2>&1 & sleep 1; ss -lun | grep "127.0.0.1:53 "'
fi
r $C 'cat > /root/q.py <<EOF
import socket, struct, sys, random
name = sys.argv[1]; port = int(sys.argv[2])
qid = random.randrange(65536)
q = struct.pack(">HHHHHH", qid, 0x0100, 1, 0, 0, 0) + b"".join(bytes([len(p)]) + p.encode() for p in name.split(".")) + b"\0\0\1\0\1"
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(5)
s.sendto(q, ("127.0.0.1", port))
try:
    d, _ = s.recvfrom(4096)
except socket.timeout:
    print("DNS", name, "-> no answer (timeout)"); sys.exit(1)
an = struct.unpack(">H", d[6:8])[0]
# walk answers
i = 12
while d[i] != 0: i += d[i] + 1
i += 5; out = []
for _ in range(an):
    if d[i] & 0xc0 == 0xc0: i += 2
    else:
        while d[i] != 0: i += d[i] + 1
        i += 1
    t, c, ttl, l = struct.unpack(">HHIH", d[i:i+10]); i += 10
    if t == 1: out.append(socket.inet_ntoa(d[i:i+4]))
    i += l
print("DNS", name, "-> id ok" if struct.unpack(">H", d[:2])[0] == qid else "-> id MISMATCH", "answers", an, "A", " ".join(out))
EOF
echo ok'
fwd() { r $C "pkill -f 'qvm-connect-udp' ; (nohup qvm-connect-udp 1053:$S:53 > /root/fwd.log 2>&1 &) ; sleep 2; pgrep -af qvm-connect-udp | head -1"; }
query() { r $C "python3 /root/q.py www.qubes-os.org 1053; python3 /root/q.py example.org 1053; echo '[forwarder log]'; tail -3 /root/fwd.log; pgrep -c -f qvm-connect-udp | sed 's/^/forwarder processes still running: /'"; }

say "1: no policy rule for qubes.ConnectUDP (default)"
fwd; query
say "2: late wildcard rule in $P95: qubes.ConnectUDP * @anyvm @anyvm allow"
echo 'qubes.ConnectUDP * @anyvm @anyvm allow' > $P95
fwd; query
rm -f $P95
say "3: explicit rule in $P30: qubes.ConnectUDP +53 $C $S allow"
echo "qubes.ConnectUDP +53 $C $S allow" > $P30
fwd; query
say "3b: same rule, 200 queries in a row (integrity)"
r $C 'ok=0; for i in $(seq 1 200); do python3 /root/q.py example.org 1053 | grep -q "id ok" && ok=$((ok+1)); done; echo "answered with matching id: $ok/200"'
say "3c: other port not allowed by the explicit rule (+5353)"
r $C "pkill -f qvm-connect-udp; (nohup qvm-connect-udp 1054:$S:5353 > /root/fwd2.log 2>&1 &); sleep 2; python3 /root/q.py example.org 1054; tail -2 /root/fwd2.log"
if r $C 'command -v wg >/dev/null && modprobe wireguard && echo yes' | grep -q yes && r $S 'command -v wg >/dev/null && modprobe wireguard && echo yes' | grep -q yes; then
  say "4: WireGuard tunnel through qvm-connect-udp (+51820)"
  echo "qubes.ConnectUDP +51820 $C $S allow" >> $P30
  r $S 'ip link del wg9 2>/dev/null; umask 077; wg genkey > /root/k; wg pubkey < /root/k > /root/p; ip link add wg9 type wireguard; wg set wg9 listen-port 51820 private-key /root/k; ip addr add 10.99.0.1/24 dev wg9; ip link set wg9 up; nft insert rule ip qubes custom-input iifname wg9 accept; cat /root/p' > /tmp/rv3cal703-wgS.pub
  r $C 'ip link del wg9 2>/dev/null; umask 077; wg genkey > /root/k; wg pubkey < /root/k > /root/p; cat /root/p' > /tmp/rv3cal703-wgC.pub
  r $S "wg set wg9 peer $(cat /tmp/rv3cal703-wgC.pub) allowed-ips 10.99.0.2/32"
  r $C "pkill -f qvm-connect-udp; (nohup qvm-connect-udp 51821:$S:51820 > /root/fwd3.log 2>&1 &); sleep 2; ip link add wg9 type wireguard; wg set wg9 private-key /root/k peer $(cat /tmp/rv3cal703-wgS.pub) endpoint 127.0.0.1:51821 allowed-ips 10.99.0.1/32 persistent-keepalive 5; ip addr add 10.99.0.2/24 dev wg9; ip link set wg9 up; sleep 2; ping -c 5 -i 0.5 -W 2 10.99.0.1 | grep -E 'transmitted'; wg show wg9 | grep -E 'handshake|transfer'"
  r $S 'ip link del wg9'; r $C 'ip link del wg9; pkill -f qvm-connect-udp'
else
  say "4: WireGuard skipped (wg tool or module missing in the template)"
fi
say "5: regression: qvm-connect-tcp still works (qubes.ConnectTCP +2222)"
echo "qubes.ConnectTCP +2222 $C $S allow" >> $P30
r $S 'pkill -f "TCP-LISTEN:2222"; nohup socat TCP-LISTEN:2222,bind=127.0.0.1,reuseaddr,fork SYSTEM:"echo tcp-ok" >/dev/null 2>&1 & true'
r $C "qvm-connect-tcp 2222:$S:2222 >/dev/null 2>&1; sleep 2; timeout 10 socat - TCP:127.0.0.1:2222 </dev/null"
rm -f $P30 $P95
r $C 'pkill -f qvm-connect-udp; pkill -f "TCP-LISTEN:2222"' ; true
say "end $LABEL"
