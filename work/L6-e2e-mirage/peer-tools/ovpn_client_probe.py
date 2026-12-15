#!/usr/bin/env python3
"""Client probe behind qubes-miragevpn testing fragmented IPv4 replies (#25) + normal regression."""
import hashlib
import socket
import struct
import subprocess
import sys

target = sys.argv[1] if len(sys.argv) > 1 else "10.99.0.1"

# 1. Regression: normal unfragmented ping (56B)
p_small = subprocess.run(["ping", "-c", "3", "-W", "2", "-s", "56", target], capture_output=True, text=True)
small_line = [l for l in p_small.stdout.splitlines() if "packets transmitted" in l]
print("1_ping_56B:", f"rc={p_small.returncode}", small_line[0] if small_line else p_small.stdout.strip())

# 2. Regression: normal unfragmented UDP echo (64B)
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

# 3. Regression: DNS redirect via Qubes resolver 10.139.1.1 -> VPN resolver 10.8.0.1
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

# 4. Regression: TCP HTTP over VPN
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

# 5. PR #25 Scenario A: Fragmented ICMP Echo Reply (ping -s 2500 > 1500 tun0 MTU!)
p_big = subprocess.run(["ping", "-c", "3", "-W", "2", "-s", "2500", target], capture_output=True, text=True)
big_lines = [l for l in p_big.stdout.splitlines() if "packets transmitted" in l or "truncated" in l or "bytes from" in l]
print("5_ping_2500B_fragmented:", f"rc={p_big.returncode}", " | ".join(big_lines))

# 6. PR #25 Scenario B: Fragmented 2500-byte UDP datagram reply over OpenVPN tunnel
expected = (hashlib.sha256(b"miragevpn-frag-seed").digest() * ((2500 // 32) + 2))[:2500]
exp_sha = hashlib.sha256(expected).hexdigest()[:16]
ok_cnt = 0
for i in range(3):
    bs = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    bs.settimeout(2.5)
    try:
        bs.sendto(b"BIG:2500", (target, 9999))
        got, _ = bs.recvfrom(8192)
        got_sha = hashlib.sha256(got).hexdigest()[:16]
        if got == expected:
            ok_cnt += 1
        print(f"6_udp_2500B_frag_try{i+1}: OK(len={len(got)} sha={got_sha} match={got == expected})")
    except Exception as e:
        print(f"6_udp_2500B_frag_try{i+1}: ERR({type(e).__name__}: {e})")
    finally:
        bs.close()
print(f"6_udp_2500B_frag_summary: {ok_cnt}/3 intact (expected_sha={exp_sha})")
