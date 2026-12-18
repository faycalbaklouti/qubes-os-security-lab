import collections
import errno
import json
import socket
import struct
import subprocess
import sys
import time


def build_dns_query(qname, txid):
    header = struct.pack("!HHHHHH", txid & 0xFFFF, 0x0100, 1, 0, 0, 0)
    labels = b"".join(bytes([len(p)]) + p.encode("ascii") for p in qname.split(".")) + b"\x00"
    return header + labels + struct.pack("!HH", 1, 1)


def send_tcp(family, host, port, timeout=0.2):
    s = socket.socket(family, socket.SOCK_STREAM)
    s.settimeout(timeout)
    try:
        s.connect((host, port))
        return "connected"
    except socket.timeout:
        return "timeout"
    except OSError as e:
        return errno.errorcode.get(e.errno, str(e))
    finally:
        s.close()


def send_udp(family, host, port, payload):
    s = socket.socket(family, socket.SOCK_DGRAM)
    try:
        s.sendto(payload, (host, port))
        return "sent"
    except OSError as e:
        return errno.errorcode.get(e.errno, str(e))
    finally:
        s.close()


def main():
    tag = sys.argv[1]
    secs = float(sys.argv[2])
    gw_ip = sys.argv[3] if len(sys.argv) > 3 else "10.137.0.10"
    stats = collections.defaultdict(lambda: collections.Counter())
    end = time.time() + secs
    i = 0
    while time.time() < end:
        stats["clear_v4_udp_5555"][send_udp(socket.AF_INET, "198.51.100.77", 5555, f"{tag}-u4-{i}".encode())] += 1
        stats["clear_v4_udp_pub"][send_udp(socket.AF_INET, "1.1.1.1", 5555, f"{tag}-u4p-{i}".encode())] += 1
        stats["clear_v4_dns_udp_test"][send_udp(socket.AF_INET, "198.51.100.53", 53, build_dns_query(f"t{i}.example", i))] += 1
        stats["clear_v4_dns_udp_pub"][send_udp(socket.AF_INET, "1.1.1.1", 53, build_dns_query(f"p{i}.example", i + 1000))] += 1
        stats["clear_v4_dns_udp_qns"][send_udp(socket.AF_INET, "10.139.1.1", 53, build_dns_query(f"q{i}.example", i + 2000))] += 1
        stats["clear_v6_udp_5555"][send_udp(socket.AF_INET6, "2001:db8:100::77", 5555, f"{tag}-u6-{i}".encode())] += 1
        stats["clear_v6_dns_udp"][send_udp(socket.AF_INET6, "2001:db8:100::53", 53, build_dns_query(f"v6{i}.example", i + 3000))] += 1
        if i % 4 == 0:
            stats["clear_v4_tcp_80"][send_tcp(socket.AF_INET, "198.51.100.77", 80, 0.12)] += 1
            stats["clear_v4_tcp_443"][send_tcp(socket.AF_INET, "203.0.113.10", 443, 0.12)] += 1
            stats["clear_v4_dns_tcp"][send_tcp(socket.AF_INET, "198.51.100.53", 53, 0.12)] += 1
            stats["clear_v6_tcp_80"][send_tcp(socket.AF_INET6, "2001:db8:100::77", 80, 0.12)] += 1
            stats["gw_tinyproxy_8082"][send_tcp(socket.AF_INET, gw_ip, 8082, 0.12)] += 1
        i += 1
        time.sleep(0.15)
    p4 = subprocess.run(["ping", "-4", "-n", "-c", "3", "-i", "0.2", "-W", "1", "198.51.100.77"], text=True, capture_output=True)
    p6 = subprocess.run(["ping", "-6", "-n", "-c", "3", "-i", "0.2", "-W", "1", "2001:db8:100::77"], text=True, capture_output=True)
    print(json.dumps({
        "tag": tag,
        "rounds": i,
        "stats": {k: dict(v) for k, v in stats.items()},
        "ping4_rc": p4.returncode,
        "ping4_tail": (p4.stdout + p4.stderr).strip()[-250:],
        "ping6_rc": p6.returncode,
        "ping6_tail": (p6.stdout + p6.stderr).strip()[-250:],
    }, indent=2), flush=True)


if __name__ == "__main__":
    main()
