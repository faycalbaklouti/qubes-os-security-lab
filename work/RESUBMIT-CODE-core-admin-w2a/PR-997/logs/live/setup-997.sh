#!/bin/bash
# Template clone with the guest packages of QubesOS/qubes-core-agent-linux#703, and two qubes on it:
# client e2e-w2a-uc and server e2e-w2a-us, both without a net qube.
# usage: setup-997.sh <dir with the #703 RPMs>
set -u
source /root/e2e/RESUBMIT-CODE-core-admin-w2a/lib.sh
D=$1 T=e2e-w2a-t703 C=e2e-w2a-uc S=e2e-w2a-us
say "setup on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id)"
for vm in $C $S $T; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
qvm-clone -q fedora-44-xfce $T || { echo CLONE_FAILED; exit 1; }
qvm-prefs $T netvm ''; qvm-prefs $T memory 800; qvm-prefs $T maxmem 1200
qvm-start -q $T || { echo START_FAILED; exit 1; }
for i in $(seq 1 60); do RT=30 r $T true >/dev/null 2>&1 && break; sleep 5; done
r $T 'rm -rf /root/rpms703; mkdir /root/rpms703'
for f in $D/*.rpm; do r $T "cat > /root/rpms703/$(basename $f)" < $f; done
say "packages before, and the upgrade"
RT=900 r $T 'cd /root/rpms703; sha256sum *.rpm; rpm -qa "qubes-core-agent*" | sort
L=""; for f in *.rpm; do n=$(rpm -qp --qf "%{NAME}" $f); rpm -q $n >/dev/null && L="$L ./$f"; done; echo "installing:$L"
rpm -Uvh --oldpackage --replacepkgs $L 2>&1 | tail -15; echo "rpm rc=$?"'
say "packages after"
r $T 'rpm -qa "qubes-core-agent*" | sort; ls -l /usr/bin/qvm-connect-udp /etc/qubes-rpc/qubes.ConnectUDP; sha256sum /usr/bin/qvm-connect-udp /usr/lib/qubes/connect-udp-service'
OK=$(r $T "rpm -q qubes-core-agent | grep -c 'l4pr703'")
qvm-shutdown --wait --timeout 300 -q $T
[ "$OK" = 1 ] || { echo SETUP_FAILED; exit 1; }
qvm-create -q -C AppVM -t $T -l red --prop netvm= --prop memory=500 --prop maxmem=500 $S
qvm-create -q -C AppVM -t $T -l red --prop netvm= --prop memory=500 --prop maxmem=500 $C
qvm-start -q $S && qvm-start -q $C || { echo START_FAILED; exit 1; }
for vm in $S $C; do for i in $(seq 1 60); do RT=30 r $vm true >/dev/null 2>&1 && break; sleep 5; done; done
r $S 'cat > /root/dns.py <<EOF
import socket
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(("127.0.0.1", 53))
while True:
    q, a = s.recvfrom(4096)
    r = q[:2] + b"\\x81\\x80" + q[4:6] + b"\\x00\\x01\\x00\\x00\\x00\\x00" + q[12:] + b"\\xc0\\x0c\\x00\\x01\\x00\\x01\\x00\\x00\\x00\\x3c\\x00\\x04" + bytes([192, 0, 2, 80])
    s.sendto(r, a)
EOF
pkill -f /root/dns.py; nohup python3 /root/dns.py >/dev/null 2>&1 & sleep 1; ss -lun | grep "127.0.0.1:53 "
pkill -f "TCP-LISTEN:2222"; nohup socat TCP-LISTEN:2222,bind=127.0.0.1,reuseaddr,fork SYSTEM:"echo tcp-ok" >/dev/null 2>&1 & sleep 1; ss -ltn | grep ":2222 "'
r $C 'cat > /root/q.py <<EOF
import socket, struct, sys, random
name = sys.argv[1]; port = int(sys.argv[2])
qid = random.randrange(65536)
q = struct.pack(">HHHHHH", qid, 0x0100, 1, 0, 0, 0) + b"".join(bytes([len(p)]) + p.encode() for p in name.split(".")) + b"\\0\\0\\1\\0\\1"
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(5)
s.sendto(q, ("127.0.0.1", port))
try:
    d, _ = s.recvfrom(4096)
except socket.timeout:
    print("DNS", name, "-> no answer (timeout)"); sys.exit(1)
ok = struct.unpack(">H", d[:2])[0] == qid
print("DNS", name, "-> answer, id", "ok" if ok else "MISMATCH", "A", socket.inet_ntoa(d[-4:]))
EOF
echo client script written; ip -br a | grep -v "^lo" | wc -l | sed "s/^/client interfaces besides lo: /"'
say "SETUP_DONE"
