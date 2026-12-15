#!/usr/bin/env python3
"""Client probe behind qubes-miragevpn testing fragmented IPv4 replies (#25) + normal regression."""
import hashlib
import socket
import struct
import subprocess
import sys

target = sys.argv[1] if len(sys.argv) > 1 else "10.99.0.1"

p_small = subprocess.run(["ping", "-c", "3", "-W", "2", "-s", "56", target], capture_output=True, text=True)
small_line = [l for l in p_small.stdout.splitlines() if "packets transmitted" in l]
print("1_ping_56B:", f"rc={p_small.returncode}", small_line[0] if small_line else p_small.stdout.strip())

us = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
us.settimeout(2.5)
try:
    us.sendto(b"hello-vpn", (target, 9999))
    r, _ = us.recvfrom(4096)
    print("2_udp_small_echo:", f"OK({r!r})")
except Exception as e:
    print(f"2_udp_small_echo: ERR({type(e).__name__}: {e})")
finally:
    us.close()

ds = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
ds.settimeout(2.5)
try:
    q = struct.pack("!HHHHHH", 0x2222, 0x0100, 1, 0, 0, 0) + b"\x03vpn\x04test\x00" + struct.pack("!HH", 1, 1)
    ds.sendto(q, ("10.139.1.1", 53))
    dr, _ = ds.recvfrom(1024)
    ans_ip = socket.inet_ntoa(dr[-4:]) if len(dr) >= 4 else "?"
    print(f"3_dns_over_vpn: OK(len={len(dr)} ip={ans_ip})")
except Exception as e:
    print(f"3_dns_over_vpn: ERR({type(e).__name__}: {e})")
finally:
    ds.close()

ts = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
ts.settimeout(3.0)
try:
    ts.connect((target, 8080))
    ts.sendall(b"GET / HTTP/1.0\r\n\r\n")
    body = ts.recv(1024).decode("utf-8", "replace").splitlines()[-1]
    print(f"4_tcp_http_over_vpn: OK({body!r})")
except Exception as e:
    print(f"4_tcp_http_over_vpn: ERR({type(e).__name__}: {e})")
finally:
    ts.close()

for sz in (2500, 3500):
    expected = (hashlib.sha256(b"miragevpn-frag-seed").digest() * ((sz // 32) + 2))[:sz]
    exp_sha = hashlib.sha256(expected).hexdigest()[:16]
    ok_cnt = 0
    for i in range(3):
        bs = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        bs.settimeout(2.5)
        try:
            bs.sendto(f"BIG:{sz}".encode(), (target, 9999))
            got, _ = bs.recvfrom(8192)
            if got == expected:
                ok_cnt += 1
        except Exception:
            pass
        finally:
            bs.close()
    print(f"5_udp_{sz}B_fragmented_reply: {ok_cnt}/3 intact (expected_sha={exp_sha})")
