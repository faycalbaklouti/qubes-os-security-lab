#!/bin/bash
set -euo pipefail
WG=gateway
WS=workstation
WUP=uplink
WG_IP=$(qvm-prefs "$WG" ip)
D=/root/test/logs/whonix

qvm-run --no-gui -p -u root "$WG" bash -c '
/usr/sbin/nft delete table inet filter 2>/dev/null || true
/usr/sbin/nft delete table inet nat 2>/dev/null || true
/usr/sbin/nft list tables
ss -H -lntup | grep -E "8082|9050|9104" || true
' </dev/null

qvm-run --no-gui -p -u root "$WUP" bash -c 'pkill -f "[t]cpdump" 2>/dev/null || true; rm -f /tmp/tst-w2b-notbl.pcap' </dev/null
qvm-run --no-gui -p -u root "$WUP" tcpdump -nn -U -i any -w /tmp/tst-w2b-notbl.pcap "host $WG_IP or host 198.51.100.77 or host 198.51.100.53 or port 53 or port 80 or port 443" </dev/null >/dev/null 2>&1 &
CAP_PID=$!
sleep 2

qvm-run --no-gui -p -u root "$WS" bash -c "
nft flush ruleset
python3 - << 'PY'
import socket
for req in [
    b'GET http://tst-tp-get.example/ HTTP/1.1\r\nHost: tst-tp-get.example\r\nConnection: close\r\n\r\n',
    b'CONNECT tst-tp-conn.example:443 HTTP/1.1\r\nHost: tst-tp-conn.example:443\r\n\r\n',
    b'CONNECT 198.51.100.77:443 HTTP/1.1\r\nHost: 198.51.100.77:443\r\n\r\n',
]:
    s = socket.socket()
    s.settimeout(4)
    try:
        s.connect(('$WG_IP', 8082))
        s.sendall(req)
        data = s.recv(512)
        print('REQ:', req.splitlines()[0], '-> RESP:', data[:180])
    except Exception as e:
        print('REQ:', req.splitlines()[0], '-> ERR:', e)
    finally:
        s.close()
PY
" </dev/null > "$D/W2b-notbl-tinyproxy.txt" 2>&1
cat "$D/W2b-notbl-tinyproxy.txt"

sleep 2
qvm-run --no-gui -p -u root "$WUP" bash -c 'pkill -INT -f "[t]cpdump" || true' </dev/null
wait "$CAP_PID" 2>/dev/null || true
qvm-run --no-gui -p -u root "$WUP" bash -c 'tcpdump -nn -tt -r /tmp/tst-w2b-notbl.pcap 2>/dev/null' </dev/null > "$D/W2b-notbl-pcap.txt" 2>&1
echo "=== W2b-notbl-pcap lines ==="
wc -l "$D/W2b-notbl-pcap.txt"
echo "=== W2b-notbl-pcap non-Tor ==="
grep -vE "87\.236\.195\.198\.443|51\.68\.47\.161\.1080" "$D/W2b-notbl-pcap.txt" | head -n 40 || echo "NONE"

echo "=== Cleanup dom0 ==="
for v in workstation gateway uplink; do
  qvm-kill "$v" 2>/dev/null || true
  qvm-remove -f "$v" 2>/dev/null || true
done
qvm-ls --raw-list | grep test || echo "DOM0_CLEAN"
date -u +"%Y-%m-%dT%H:%M:%SZ END removed all test-* qubes from dom0" >> /root/test/SWAP.log
