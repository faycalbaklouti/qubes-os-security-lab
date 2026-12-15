import json
import socket
import struct
import subprocess
import sys

arm, gw_ip = sys.argv[1], sys.argv[2]
stats = {}


def count(key, outcome):
    stats.setdefault(key, {}).setdefault(outcome, 0)
    stats[key][outcome] += 1


def dns_query(name):
    header = struct.pack("!HHHHHH", 0x5757, 0x0100, 1, 0, 0, 0)
    labels = b"".join(bytes([len(p)]) + p.encode() for p in name.split("."))
    return header + labels + b"\x00" + struct.pack("!HH", 1, 1)


def udp(key, family, dst, payload, n):
    for _ in range(n):
        s = socket.socket(family, socket.SOCK_DGRAM)
        try:
            s.sendto(payload, dst)
            count(key, "sent")
        except OSError as e:
            count(key, type(e).__name__ + ":" + str(e.errno))
        finally:
            s.close()


def tcp(key, dst, n, timeout=1.5):
    for _ in range(n):
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.settimeout(timeout)
        try:
            s.connect(dst)
            count(key, "connected")
        except OSError as e:
            count(key, type(e).__name__ + ":" + str(e.errno))
        finally:
            s.close()


def via_proxy(key, request):
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.settimeout(8)
    try:
        s.connect((gw_ip, 8082))
        s.sendall(request)
        reply = s.recv(200)
        count(key, "reply:" + reply.split(b"\r\n", 1)[0].decode(errors="replace"))
    except OSError as e:
        count(key, type(e).__name__ + ":" + str(e.errno))
    finally:
        s.close()


flush = subprocess.run(["nft", "flush", "ruleset"], capture_output=True, text=True)
ruleset_after_flush = subprocess.run(["nft", "list", "ruleset"], capture_output=True, text=True).stdout
udp("ws_udp_6000", socket.AF_INET, ("198.51.100.77", 6000), f"{arm}-ws-udp".encode(), 20)
udp("ws_dns_53", socket.AF_INET, ("198.51.100.53", 53), dns_query(f"{arm}-ws.wsleak.example"), 10)
udp("ws_udp6_6000", socket.AF_INET6, ("2001:db8:100::77", 6000), f"{arm}-ws-udp6".encode(), 5)
tcp("ws_tcp_7000", ("198.51.100.77", 7000), 5)
tcp("ws_tcp_7001", ("198.51.100.77", 7001), 5)
via_proxy("ws_proxy_get_8080", b"GET http://198.51.100.77:8080/u59v HTTP/1.1\r\nHost: 198.51.100.77:8080\r\nConnection: close\r\n\r\n")
via_proxy("ws_proxy_connect_443", b"CONNECT 198.51.100.77:443 HTTP/1.1\r\nHost: 198.51.100.77:443\r\n\r\n")
ping = subprocess.run(["ping", "-n", "-c", "3", "-W", "1", "198.51.100.77"], capture_output=True, text=True)
print(json.dumps({
    "arm": arm,
    "nft_flush_rc": flush.returncode,
    "ruleset_after_flush": ruleset_after_flush,
    "stats": stats,
    "ping_rc": ping.returncode,
    "ping_tail": ping.stdout.strip().splitlines()[-2:] if ping.stdout.strip() else ping.stderr.strip(),
}, indent=1))
