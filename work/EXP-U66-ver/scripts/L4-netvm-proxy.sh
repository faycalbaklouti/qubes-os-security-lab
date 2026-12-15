#!/bin/bash
set -u
L=/root/completion-20261212/exp-u66-ver
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }
FW=e2e-exp-u66-ver-fw; NET=e2e-exp-u66-ver-net
POL=/etc/qubes/policy.d/29-e2e-exp-u66-ver.policy

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run xl info free_memory

say "OpenBSD net qube with the Qubes service qubes-updates-proxy on, uplink $FW"
qvm-check $NET >/dev/null 2>&1 || run qvm-create --class AppVM --template openbsd-8 --label yellow $NET
run qvm-prefs $NET provides_network True
run qvm-prefs $NET netvm $FW
run qvm-prefs $NET memory 1024
run qvm-prefs $NET maxmem 1024
run qvm-prefs $NET qrexec_timeout 3600
run qvm-service $NET qubes-updates-proxy on
qvm-check --running $FW >/dev/null 2>&1 || run qvm-start $FW
T0=$(date +%s); run qvm-start $NET; echo "$NET start took $(( $(date +%s) - T0 )) s"

say "upstream recorder in $FW on 198.51.100.1:18080 (documentation address on lo)"
cat > fw-upstream.py <<'P'
import socket
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("198.51.100.1", 18080)); s.listen(8); s.settimeout(600)
while True:
    c, a = s.accept()
    d = c.recv(4096)
    with open("/tmp/u66ver-upstream.log", "ab") as f:
        f.write(repr(d).encode() + b"\n")
    c.sendall(b"HTTP/1.0 200 OK\r\nContent-Length: 12\r\n\r\nUPSTREAM-OK\n"); c.close()
P
qvm-run -p -u root $FW 'ip addr show dev lo | grep -q 198.51.100.1 || ip addr add 198.51.100.1/32 dev lo; nft list chain ip qubes custom-input | grep -q 198.51.100.1 || nft insert rule ip qubes custom-input ip daddr 198.51.100.1 tcp dport 18080 accept; rm -f /tmp/u66ver-upstream.log; cat > /tmp/fw-upstream.py' < fw-upstream.py 2>&1; echo "[rc=$?]"
qvm-run -p -u root $FW 'python3 /tmp/fw-upstream.py' < /dev/null > fw-upstream.out 2>&1 &
REC_PID=$!
sleep 3
run qvm-run -p -u root $FW 'ip -4 addr show dev lo | grep 198.51; ss -ltn | grep 18080'

cat > guest-L4-wait.sh <<'G'
i=0; while [ ! -f /var/run/qubes/qubes-late.done ] && [ $i -lt 180 ]; do sleep 1; i=$((i+1)); done
j=0; while ! netstat -ln -f inet | grep -q '127.0.0.1.8082' && [ $j -lt 120 ]; do sleep 1; j=$((j+1)); done
echo "late.done after ${i}s, proxy listening after ${j}s more"
ps -axo user,pid,args | grep "[q]ubes-updates-proxy"
netstat -ln -f inet | grep 8082
G
echo "\$ qvm-run -p -u root $NET 'sh -s' < guest-L4-wait.sh"; qvm-run -p -u root $NET 'sh -s' < guest-L4-wait.sh 2>&1; echo "[rc=$?]"

say "calls through qrexec: $FW -> $NET qubes.UpdatesProxy (stand-in for a template; the service does not look at the caller)"
echo "qubes.UpdatesProxy * $FW $NET allow" > $POL
run cat $POL
call() {
  local name=$1 req=$2
  local r
  r=$(printf "$req" | qvm-run -p -u root $FW "qrexec-client-vm $NET qubes.UpdatesProxy" 2>&1 | head -1 | tr -d '\r')
  printf '%-40s -> %s\n' "$name" "${r:-<no response>}"
}
call "GET http://127.0.0.1:22/ (control)"        'GET http://127.0.0.1:22/ HTTP/1.1\r\nHost: x\r\n\r\n'
call "GET http://[::ffff:127.0.0.1]:22/"          'GET http://[::ffff:127.0.0.1]:22/ HTTP/1.1\r\nHost: x\r\n\r\n'
call "CONNECT [::ffff:127.0.0.1]:443"              'CONNECT [::ffff:127.0.0.1]:443 HTTP/1.1\r\n\r\n'
call "GET http://198.51.100.1:18080/ok (control)" 'GET http://198.51.100.1:18080/ok HTTP/1.1\r\nHost: 198.51.100.1\r\n\r\n'
call "bare LF in request line"                     'GET http://198.51.100.1:18080/p\nX-Injected:yes HTTP/1.1\r\nHost: 198.51.100.1\r\n\r\n'
run rm -f $POL

say "what the upstream received, and the proxy log in $NET"
run qvm-run -p -u root $FW 'cat /tmp/u66ver-upstream.log'
kill $REC_PID 2>/dev/null
run qvm-run -p -u root $NET 'cat /var/log/qubes/qubes-updates-proxy.log'
run qvm-shutdown --wait $NET
echo "L4-DONE"
