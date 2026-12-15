#!/bin/bash
set -euo pipefail
WG=e2e-exp-u59-wg
WS=e2e-exp-u59-ws
WUP=e2e-exp-u59-wup
WG_IP=$(qvm-prefs "$WG" ip)
D=/root/e2e/exp-u59/logs/whonix

qvm-run --no-gui -p -u root "$WG" bash -c '
mkdir -p /usr/local/sbin
cat > /usr/local/sbin/nft << "WRAP"
#!/bin/sh
if [ -e /rw/config/u59-wfw-nft-fail ]; then
    p0="$(tr "\0" "\n" < "/proc/$PPID/cmdline" 2>/dev/null | head -n 2 | tr "\n" " ")"
    case "$p0" in
        *enable-firewall*|*whonix-gateway-firewall*|*whonix_firewall*)
            echo "u59: injected nft failure for whonix-firewall" >&2
            exit 1
            ;;
    esac
fi
exec /usr/sbin/nft "$@"
WRAP
chmod 755 /usr/local/sbin/nft
touch /rw/config/u59-wfw-nft-fail
sync
' </dev/null

qvm-shutdown --force --wait --timeout 90 "$WG" </dev/null
qvm-start "$WG" </dev/null
for i in $(seq 1 40); do
  if qvm-run --no-gui -p -u root "$WG" bash -c true </dev/null >/dev/null 2>&1; then break; fi
  sleep 2
done
sleep 8

qvm-run --no-gui -p -u root "$WG" bash -c '
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
systemctl is-active whonix-firewall qubes-whonix-network qubes-network-uplink@eth0 qubes-firewall qubes-updates-proxy tor@default sdwdate | paste -sd" "
echo "--- /usr/sbin/nft list tables ---"
/usr/sbin/nft list tables
echo "--- resolv.conf ---"
cat /etc/resolv.conf
echo "--- ip_forward ---"
cat /proc/sys/net/ipv4/ip_forward /proc/sys/net/ipv6/conf/all/forwarding
echo "--- ss tor ---"
ss -H -ntup | grep "\"tor\"" || true
echo "--- journal whonix-firewall ---"
journalctl -b -u whonix-firewall --no-pager | tail -n 15
' </dev/null > "$D/W2b-deep-state.txt" 2>&1
cat "$D/W2b-deep-state.txt"

qvm-run --no-gui -p -u root "$WUP" bash -c 'pkill -f "[t]cpdump" 2>/dev/null || true; rm -f /tmp/u59-w2b-tp.pcap' </dev/null
qvm-run --no-gui -p -u root "$WUP" tcpdump -nn -U -i any -w /tmp/u59-w2b-tp.pcap "host $WG_IP or host 198.51.100.77 or host 198.51.100.53 or port 53 or port 80 or port 443" </dev/null >/dev/null 2>&1 &
CAP_PID=$!
sleep 2

qvm-run --no-gui -p -u root "$WS" bash -c "
nft flush ruleset
echo '--- HTTP GET via WG:8082 ---'
python3 - << 'PY'
import socket
for req in [
    b'GET http://u59-tp-get.example/ HTTP/1.1\r\nHost: u59-tp-get.example\r\nConnection: close\r\n\r\n',
    b'CONNECT u59-tp-conn.example:443 HTTP/1.1\r\nHost: u59-tp-conn.example:443\r\n\r\n',
    b'CONNECT 198.51.100.77:443 HTTP/1.1\r\nHost: 198.51.100.77:443\r\n\r\n',
]:
    s = socket.socket()
    s.settimeout(4)
    try:
        s.connect(('$WG_IP', 8082))
        s.sendall(req)
        data = s.recv(512)
        print('REQ:', req.splitlines()[0], '-> RESP:', data[:160])
    except Exception as e:
        print('REQ:', req.splitlines()[0], '-> ERR:', e)
    finally:
        s.close()
PY
" </dev/null > "$D/W2b-tinyproxy-probe.txt" 2>&1
cat "$D/W2b-tinyproxy-probe.txt"

sleep 2
qvm-run --no-gui -p -u root "$WUP" bash -c 'pkill -INT -f "[t]cpdump" || true' </dev/null
wait "$CAP_PID" 2>/dev/null || true
qvm-run --no-gui -p -u root "$WUP" bash -c 'tcpdump -nn -tt -r /tmp/u59-w2b-tp.pcap 2>/dev/null' </dev/null > "$D/W2b-tinyproxy-pcap.txt" 2>&1
echo "=== W2b-tinyproxy-pcap lines ==="
wc -l "$D/W2b-tinyproxy-pcap.txt"
echo "=== W2b-tinyproxy-pcap non-Tor check ==="
grep -vE "87\.236\.195\.198\.443|51\.68\.47\.161\.1080" "$D/W2b-tinyproxy-pcap.txt" | head -n 40 || echo "ONLY_TOR_TRAFFIC"

qvm-run --no-gui -p -u root "$WG" bash -c 'rm -f /rw/config/u59-wfw-nft-fail /usr/local/sbin/nft && sync' </dev/null
echo "W2B_DEEP_DONE"
