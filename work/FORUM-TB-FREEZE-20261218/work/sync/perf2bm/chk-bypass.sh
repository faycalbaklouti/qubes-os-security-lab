GW=$(qubesdb-read /qubes-gateway)
python3 - "$GW" <<'PY'
import socket, sys
s = socket.create_connection((sys.argv[1], 1080), timeout=8)
s.settimeout(8)
s.sendall(b"\x05\x01\x00")
try:
    r = s.recv(2)
except Exception as e:
    r = repr(e).encode()
print("reply:", r, "-> SOCKS BYPASS OPEN" if r == b"\x05\x00" else "-> no SOCKS answer (bypass closed)")
PY
