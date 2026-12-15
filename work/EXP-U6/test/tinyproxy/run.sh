#!/bin/bash
# Benign tinyproxy-updates.conf behaviour checks (no external network needed).
set -u
mkdir -p /etc/tinyproxy /usr/share/qubes /var/run/tinyproxy-updates
cp /t/tinyproxy-updates.conf /t/updates-blacklist /etc/tinyproxy/
cp /t/tinyproxy-neutral.html /usr/share/qubes/
chown tinyproxy: /var/run/tinyproxy-updates
sed -i "s/^Syslog On/#Syslog On/" /etc/tinyproxy/tinyproxy-updates.conf
echo "LogFile \"/var/run/tinyproxy-updates/log\"" >> /etc/tinyproxy/tinyproxy-updates.conf
tinyproxy -v
tinyproxy -d -c /etc/tinyproxy/tinyproxy-updates.conf & sleep 1
# local test origins: HTTP on 127.0.0.2:8000 (python), TCP on 127.0.0.1:22 (nc-like python)
python3 -m http.server 8000 --bind 127.0.0.2 >/dev/null 2>&1 & 
python3 -c "import socket;s=socket.socket();s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1);s.bind((\"127.0.0.1\",2222));s.listen(9);import time;time.sleep(30)" &
sleep 1
P="-s -o /dev/null -w %{http_code} --max-time 8 -x http://127.0.0.1:8082"
t() { printf "%-58s -> %s\n" "$1" "$(curl $P "${@:2}" 2>&1)"; }
t "GET http://127.0.0.1:8082/ (blacklisted self)" http://127.0.0.1:8082/
t "GET http://10.137.255.254/ (blacklisted proxy IP)" http://10.137.255.254/
t "GET http://localhost:8082/ (self via name)" http://localhost:8082/
t "GET http://[::1]:8082/ (self via IPv6)" "http://[::1]:8082/"
t "GET http://127.0.0.2:8000/ (other loopback origin)" http://127.0.0.2:8000/
t "CONNECT 127.0.0.1:2222 (non-allowed port)" -p https://127.0.0.1:2222/
t "CONNECT 127.0.0.2:443 (allowed port, nothing listening)" -p https://127.0.0.2:443/
t "GET http://127.0.0.2:8000/ via Host spoof" -H "Host: 127.0.0.1:8082" http://127.0.0.2:8000/
echo "--- raw malformed requests"
for req in "GET / HTTP/1.0" "GET http://127.0.0.1:8082/ HTTP/1.0" "CONNECT 127.0.0.1:443 HTTP/1.0" "GARBAGE" "GET http://127%2e0.0.1:8082/ HTTP/1.0" "GET http://[127.0.0.1]:8082/ HTTP/1.0"; do
  out=$(python3 -c "import socket,sys;s=socket.create_connection((\"127.0.0.1\",8082));s.settimeout(5);s.sendall(sys.argv[1].encode()+b\"\r\n\r\n\");d=b\"\"
try:
  while True:
    c=s.recv(4096)
    if not c: break
    d+=c
except Exception: pass
print(d.split(b\"\r\n\")[0].decode(errors=\"replace\"))" "$req")
  printf "%-45s -> %s\n" "$req" "$out"
done
echo "--- proxy still alive:"; curl $P http://127.0.0.2:8000/; echo
echo "--- log excerpt"; grep -E "filtered|Proxying refused|CONNECT|denied|Error|ERROR" /var/run/tinyproxy-updates/log | sed "s/^[A-Z]* *[A-Za-z]* [0-9]* [0-9:.]* //" | head -30
