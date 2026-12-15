#!/bin/bash
set -u
L=/root/e2e/exp-u66
cd "$L" || exit 1
exec > "$L/D2-openbsd-netvm.log" 2>&1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
# Shut down e2e-exp-u66-obsd first to keep free RAM high
run qvm-shutdown --wait e2e-exp-u66-obsd
run xl info free_memory

say "create throwaway OpenBSD drop 2 netvm (e2e-exp-u66-obsd-net) with qubes-updates-proxy ON, behind e2e-exp-u66-fw"
qvm-remove -f e2e-exp-u66-obsd-net 2>/dev/null || true
run qvm-create --class AppVM --template openbsd-8 --label yellow e2e-exp-u66-obsd-net
run qvm-prefs e2e-exp-u66-obsd-net provides_network True
run qvm-prefs e2e-exp-u66-obsd-net netvm e2e-exp-u66-fw
run qvm-prefs e2e-exp-u66-obsd-net memory 1024
run qvm-prefs e2e-exp-u66-obsd-net maxmem 1024
run qvm-prefs e2e-exp-u66-obsd-net qrexec_timeout 600
run qvm-service e2e-exp-u66-obsd-net qubes-updates-proxy on

T0=$(date +%s)
run qvm-start e2e-exp-u66-obsd-net
echo "e2e-exp-u66-obsd-net start took $(( $(date +%s) - T0 )) s"

say "start upstream RFC5737 HTTP echo listener on e2e-exp-u66-fw (198.51.100.1:18080)"
qvm-run -p -u root e2e-exp-u66-fw 'ip addr add 198.51.100.1/32 dev lo 2>/dev/null || true; nft insert rule ip qubes custom-input ip daddr 198.51.100.1 tcp dport 18080 accept 2>/dev/null || true; rm -f /tmp/upx-upstream.log' </dev/null 2>&1
qvm-run -p -u root e2e-exp-u66-fw 'python3 -c "import socket; s=socket.socket(); s.setsockopt(1,2,1); s.bind((\"198.51.100.1\",18080)); s.listen(5); s.settimeout(45); c,a=s.accept(); d=c.recv(4096); open(\"/tmp/upx-upstream.log\",\"wb\").write(repr(d).encode()+b\"\n\"); c.sendall(b\"HTTP/1.0 200 OK\r\nContent-Length: 2\r\n\r\nOK\"); c.close(); s.close()"' </dev/null >/tmp/fw_echo.log 2>&1 &
ECHO_PID=$!
sleep 2

say "run netvm + Security finding 2 fix + qubes-updates-proxy live tests inside e2e-exp-u66-obsd-net"
run qvm-run -p -u root e2e-exp-u66-obsd-net '
i=0; while [ ! -f /var/run/qubes/qubes-late.done ] && [ $i -lt 90 ]; do sleep 1; i=$((i+1)); done
# Wait for qubes-xnb-net to load /var/run/qubes-pf.conf and start qubes-updates-proxy
j=0; while [ ! -s /var/run/qubes-pf.conf ] && [ $j -lt 30 ]; do sleep 1; j=$((j+1)); done
sleep 4
echo "=== 1. doas.conf MUST be ABSENT on a netvm ==="
ls -la /etc/doas.conf 2>&1 || true
grep "qubes-user-calls" /var/log/qubes/qubes-late.log /var/log/messages 2>/dev/null | tail -n 5
echo "=== 2. Processes and listening sockets ==="
ps ax -o pid,user,comm,args | grep -E "qubes-xnb-net|qubes-firewall-pf|qubes-updates-proxy|sshd" | grep -v grep
netstat -ln -f inet | grep -E "8082|:22"
echo "=== 3. Security finding 2 fix: qubes-setup-network v9 must NOT overwrite netvm pf ruleset ==="
BEFORE_PF=$(pfctl -sr | sha256)
/usr/local/sbin/qubes-setup-network
AFTER_PF=$(pfctl -sr | sha256)
echo "PF_SHA before=$BEFORE_PF after=$AFTER_PF match=$( [ "$BEFORE_PF" = "$AFTER_PF" ] && echo YES || echo NO )"
grep "qubes-setup-network" /var/log/messages /var/log/daemon 2>/dev/null | tail -n 5
echo "=== 4. Test qubes-updates-proxy live on OpenBSD ==="
/usr/local/bin/python3 -c "
import socket
def probe(req):
    s = socket.create_connection((\"127.0.0.1\", 8082), timeout=5)
    s.sendall(req)
    out = s.recv(4096)
    s.close()
    return out.splitlines()[0] if out else b\"EMPTY\"
tests = [
    (\"127.0.0.1:22\", b\"GET http://127.0.0.1:22/ HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n\"),
    (\"10.137.255.254:80\", b\"GET http://10.137.255.254:80/ HTTP/1.1\r\nHost: x\r\n\r\n\"),
    (\"[::1]:22\", b\"GET http://[::1]:22/ HTTP/1.1\r\nHost: x\r\n\r\n\"),
    (\"[::ffff:127.0.0.1]:22\", b\"GET http://[::ffff:127.0.0.1]:22/ HTTP/1.1\r\nHost: x\r\n\r\n\"),
    (\"CONNECT :22\", b\"CONNECT example.com:22 HTTP/1.1\r\n\r\n\"),
    (\"CONNECT [::ffff:127.0.0.1]:443\", b\"CONNECT [::ffff:127.0.0.1]:443 HTTP/1.1\r\n\r\n\"),
    (\"LF log injection (denied)\", b\"GET http://127.0.0.1:22/a\nFORGED_LOG_LINE HTTP/1.1\r\nHost: x\r\n\r\n\"),
    (\"LF smuggling to 198.51.100.1:18080\", b\"GET http://198.51.100.1:18080/p\nX-Smuggled:yes HTTP/1.1\r\nHost: 198.51.100.1\r\n\r\n\"),
]
for name, req in tests:
    print(f\"{name:36s} -> {probe(req)}\")
"
echo "--- qubes-updates-proxy.log ---"
cat /var/log/qubes/qubes-updates-proxy.log 2>&1 || true
echo "--- qubes-firewall.log ---"
cat /var/log/qubes/qubes-firewall.log 2>&1 || true
'

wait $ECHO_PID 2>/dev/null || true
say "upstream HTTP echo captured on e2e-exp-u66-fw (proving bare LF smuggling over OpenBSD qubes-updates-proxy)"
run qvm-run -p -u root e2e-exp-u66-fw 'cat /tmp/upx-upstream.log 2>&1 || echo NO_UPSTREAM_HIT'

say "test qubes.UpdatesProxy qrexec path into OpenBSD netvm from e2e-exp-u66-fw"
cat > /etc/qubes/policy.d/29-e2e-exp-u66.policy << 'POL'
qubes.UpdatesProxy * e2e-exp-u66-fw e2e-exp-u66-obsd-net allow
POL
run qvm-run -p -u root e2e-exp-u66-fw 'printf "GET http://127.0.0.1:22/ HTTP/1.1\r\nHost: x\r\n\r\n" | qrexec-client-vm e2e-exp-u66-obsd-net qubes.UpdatesProxy'
rm -f /etc/qubes/policy.d/29-e2e-exp-u66.policy

say "shutdown and remove e2e-exp-u66-obsd-net"
run qvm-shutdown --wait e2e-exp-u66-obsd-net
run qvm-remove -f e2e-exp-u66-obsd-net
echo "D2-DONE"
