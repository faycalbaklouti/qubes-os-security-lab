#!/usr/bin/env python3
import socket, struct, subprocess, sys
tag = sys.argv[1]

p = subprocess.run(["ping", "-c", "2", "-W", "2", "198.51.100.7"], capture_output=True, text=True)
pline = [l for l in p.stdout.splitlines() if "packets transmitted" in l]
summary = pline[0] if pline else "no-output"
print(f"[{tag}] ping_198.51.100.7: rc={p.returncode} {summary}")

ds = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
ds.settimeout(2.0)
try:
    q = struct.pack("!HHHHHH", 0x3333, 0x0100, 1, 0, 0, 0) + b"\x04good\x04test\x00" + struct.pack("!HH", 1, 1)
    ds.sendto(q, ("10.139.1.1", 53))
    r, _ = ds.recvfrom(512)
    print(f"[{tag}] dns_query: OK(ip={socket.inet_ntoa(r[-4:])})")
except Exception as e:
    print(f"[{tag}] dns_query: ERR({type(e).__name__})")
finally:
    ds.close()

us = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
us.settimeout(2.0)
try:
    us.sendto(b"good-udp", ("198.51.100.7", 9999))
    r, _ = us.recvfrom(512)
    print(f"[{tag}] udp_echo: OK({r!r})")
except Exception as e:
    print(f"[{tag}] udp_echo: ERR({type(e).__name__})")
finally:
    us.close()

ts = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
ts.settimeout(2.5)
try:
    ts.connect(("198.51.100.7", 8080))
    ts.sendall(b"GET / HTTP/1.0\r\n\r\n")
    body = ts.recv(512).decode("utf-8", "replace").splitlines()[-1]
    print(f"[{tag}] http_get: OK({body!r})")
except Exception as e:
    print(f"[{tag}] http_get: ERR({type(e).__name__})")
finally:
    ts.close()
