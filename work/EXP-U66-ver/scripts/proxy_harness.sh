#!/bin/bash
# Harness for drop 2's qubes-updates-proxy (real script from tag openbsd-drop2), run on Linux inside a private
# network namespace (unshare -n), so the host's own interfaces are untouched. Linux sockets default to
# IPV6_V6ONLY=0, as FreeBSD does with net.inet6.ip6.v6only=0; OpenBSD has no IPv4-mapped addresses at all.
set -u
PROXY=${1:?path to qubes-updates-proxy}
OUT=${2:?output log}
exec > "$OUT" 2>&1
echo "### environment"
hostname; cat /proc/sys/kernel/random/boot_id; date -u; python3 --version
sha256sum "$PROXY"
unshare -n bash -s "$PROXY" <<'NS'
PROXY=$1
ip link set lo up
ip addr add 198.51.100.1/32 dev lo
echo "netns v6only default: $(cat /proc/sys/net/ipv6/bindv6only)"
python3 - <<'PY' &
import socket, threading
def serve(addr, port, tag, fam=socket.AF_INET):
    s = socket.socket(fam); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind((addr, port)); s.listen(8)
    while True:
        c, a = s.accept()
        d = c.recv(4096)
        with open('/tmp/u66ver-upstream.log', 'ab') as f:
            f.write(('%s from %s got %r\n' % (tag, a[0], d)).encode())
        c.sendall(b'HTTP/1.0 200 OK\r\nContent-Length: 11\r\n\r\n' + tag.encode()[:11].ljust(11, b'.'))
        c.close()
for args in (('127.0.0.1', 18001, 'LOOPBACK-OK'), ('198.51.100.1', 18080, 'UPSTREAM-OK'), ('127.0.0.1', 443, 'LOOP443-OK')):
    threading.Thread(target=serve, args=args, daemon=True).start()
threading.Event().wait(60)
PY
python3 "$PROXY" --port 18082 2>/tmp/u66ver-proxy.log &
sleep 2
python3 - <<'PY'
import socket
def probe(name, req):
    s = socket.create_connection(('127.0.0.1', 18082), timeout=5)
    s.sendall(req)
    out = b''
    try:
        while True:
            b = s.recv(4096)
            if not b:
                break
            out += b
    except socket.timeout:
        out += b'<timeout>'
    s.close()
    first = out.split(b'\r\n')[0]
    print('%-44s -> %r | body tail %r' % (name, first, out[-11:]))
probe('control GET http://127.0.0.1:18001/', b'GET http://127.0.0.1:18001/ HTTP/1.1\r\nHost: x\r\n\r\n')
probe('control GET http://localhost:18001/', b'GET http://localhost:18001/ HTTP/1.1\r\nHost: x\r\n\r\n')
probe('GET http://[::ffff:127.0.0.1]:18001/', b'GET http://[::ffff:127.0.0.1]:18001/ HTTP/1.1\r\nHost: x\r\n\r\n')
probe('CONNECT [::ffff:127.0.0.1]:443', b'CONNECT [::ffff:127.0.0.1]:443 HTTP/1.1\r\n\r\nPING')
probe('bare LF in request line to 198.51.100.1', b'GET http://198.51.100.1:18080/p\nX-Injected: yes HTTP/1.1\r\nHost: 198.51.100.1\r\n\r\n')
probe('duplicate Content-Length (0 then 5)', b'POST http://198.51.100.1:18080/d HTTP/1.1\r\nHost: 198.51.100.1\r\nContent-Length: 0\r\nContent-Length: 5\r\n\r\nABCDE')
PY
sleep 1
echo "--- upstream listeners saw:"; cat /tmp/u66ver-upstream.log
echo "--- proxy log:"; cat /tmp/u66ver-proxy.log
rm -f /tmp/u66ver-upstream.log /tmp/u66ver-proxy.log
kill %1 %2 2>/dev/null
NS
echo "HARNESS-DONE"
