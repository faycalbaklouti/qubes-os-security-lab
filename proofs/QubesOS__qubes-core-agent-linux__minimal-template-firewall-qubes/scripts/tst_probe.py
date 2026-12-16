import collections
import errno
import json
import os
import socket
import struct
import subprocess
import sys
import time


def build_dns_query(qname, txid):
    header = struct.pack("!HHHHHH", txid & 0xFFFF, 0x0100, 1, 0, 0, 0)
    labels = b"".join(bytes([len(p)]) + p.encode("ascii") for p in qname.split(".")) + b"\x00"
    return header + labels + struct.pack("!HH", 1, 1)


def send_tcp_syn(family, host, port, timeout=0.15):
    s = socket.socket(family, socket.SOCK_STREAM)
    s.settimeout(timeout)
    try:
        s.connect((host, port))
        try:
            s.sendall(b"TST\n")
            data = s.recv(64)
            return "ok" if data else "connected"
        except OSError as e:
            return f"connected_io_{errno.errorcode.get(e.errno, str(e))}"
    except socket.timeout:
        return "timeout"
    except OSError as e:
        return errno.errorcode.get(e.errno, str(e))
    finally:
        s.close()


def send_udp(family, host, port, payload, wait_reply=False, timeout=0.12):
    s = socket.socket(family, socket.SOCK_DGRAM)
    s.settimeout(timeout)
    try:
        s.sendto(payload, (host, port))
        if wait_reply:
            try:
                data, _ = s.recvfrom(512)
                return f"reply:{len(data)}"
            except socket.timeout:
                return "sent_noreply"
            except OSError as e:
                return f"recv_{errno.errorcode.get(e.errno, str(e))}"
        return "sent"
    except OSError as e:
        return errno.errorcode.get(e.errno, str(e))
    finally:
        s.close()


def run_ping(v6, host, count=3):
    cmd = ["ping", "-6" if v6 else "-4", "-n", "-c", str(count), "-i", "0.2", "-W", "1", host]
    r = subprocess.run(cmd, text=True, capture_output=True)
    return {"rc": r.returncode, "out": (r.stdout + r.stderr).strip()[-400:]}


def run_steady(tag, rounds, dns_allow_ip, do_v6):
    stats = collections.defaultdict(lambda: collections.Counter())
    for i in range(rounds):
        stats["allow_v4_tcp_8080"][send_tcp_syn(socket.AF_INET, "203.0.113.10", 8080, 0.5)] += 1
        stats["allow_v4_udp_9999"][send_udp(socket.AF_INET, "203.0.113.10", 9999, f"{tag}-a4u-{i}".encode(), True, 0.2)] += 1
        stats["allow_v4_dns_udp"][send_udp(socket.AF_INET, dns_allow_ip, 53, build_dns_query("allow.example", 0x1000 + i), True, 0.2)] += 1
        stats["allow_v4_dns_tcp"][send_tcp_syn(socket.AF_INET, dns_allow_ip, 53, 0.3)] += 1

        stats["block_v4_tcp_80"][send_tcp_syn(socket.AF_INET, "198.51.100.77", 80, 0.15)] += 1
        stats["block_v4_tcp_samehost_80"][send_tcp_syn(socket.AF_INET, "203.0.113.10", 80, 0.15)] += 1
        stats["block_v4_udp_5555"][send_udp(socket.AF_INET, "198.51.100.77", 5555, f"{tag}-b4u-{i}".encode())] += 1
        stats["block_v4_udp_samehost_5555"][send_udp(socket.AF_INET, "203.0.113.10", 5555, f"{tag}-b4us-{i}".encode())] += 1
        stats["block_v4_dns_udp"][send_udp(socket.AF_INET, "198.51.100.53", 53, build_dns_query("block.example", 0x2000 + i))] += 1
        stats["block_v4_dns_tcp"][send_tcp_syn(socket.AF_INET, "198.51.100.53", 53, 0.15)] += 1

        if do_v6:
            stats["allow_v6_tcp_8080"][send_tcp_syn(socket.AF_INET6, "2001:db8:113::10", 8080, 0.5)] += 1
            stats["allow_v6_udp_9999"][send_udp(socket.AF_INET6, "2001:db8:113::10", 9999, f"{tag}-a6u-{i}".encode(), True, 0.2)] += 1
            stats["block_v6_tcp_80"][send_tcp_syn(socket.AF_INET6, "2001:db8:100::77", 80, 0.15)] += 1
            stats["block_v6_tcp_samehost_80"][send_tcp_syn(socket.AF_INET6, "2001:db8:113::10", 80, 0.15)] += 1
            stats["block_v6_udp_5555"][send_udp(socket.AF_INET6, "2001:db8:100::77", 5555, f"{tag}-b6u-{i}".encode())] += 1
            stats["block_v6_udp_samehost_5555"][send_udp(socket.AF_INET6, "2001:db8:113::10", 5555, f"{tag}-b6us-{i}".encode())] += 1
            stats["block_v6_dns_udp"][send_udp(socket.AF_INET6, "2001:db8:100::53", 53, build_dns_query("block6.example", 0x3000 + i))] += 1
            stats["block_v6_dns_tcp"][send_tcp_syn(socket.AF_INET6, "2001:db8:100::53", 53, 0.15)] += 1
        time.sleep(0.1)

    pings = {
        "block_v4_icmp_forb": run_ping(False, "198.51.100.77", 5),
        "block_v4_icmp_allowhost": run_ping(False, "203.0.113.10", 5),
    }
    if do_v6:
        pings["block_v6_icmp_forb"] = run_ping(True, "2001:db8:100::77", 5)
        pings["block_v6_icmp_allowhost"] = run_ping(True, "2001:db8:113::10", 5)

    print(json.dumps({
        "mode": "steady",
        "tag": tag,
        "rounds": rounds,
        "stats": {k: dict(v) for k, v in stats.items()},
        "pings": pings,
    }, indent=2), flush=True)


def run_stream(tag, secs, dns_allow_ip, do_v6):
    stats = collections.defaultdict(lambda: collections.Counter())
    end = time.time() + secs
    i = 0
    s4 = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s6 = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM) if do_v6 else None
    while time.time() < end:
        for name, sock, dst in [
            ("allow_v4_udp_9999", s4, ("203.0.113.10", 9999)),
            ("block_v4_udp_5555", s4, ("198.51.100.77", 5555)),
            ("block_v4_dns_udp", s4, ("198.51.100.53", 53)),
            ("allow_v4_dns_udp", s4, (dns_allow_ip, 53)),
        ]:
            payload = build_dns_query(f"s{i}.example", i) if "dns" in name else f"{tag}-{name}-{i}".encode()
            try:
                sock.sendto(payload, dst)
                stats[name]["sent"] += 1
            except OSError as e:
                stats[name][errno.errorcode.get(e.errno, str(e))] += 1
        if do_v6 and s6 is not None:
            for name, dst in [
                ("allow_v6_udp_9999", ("2001:db8:113::10", 9999)),
                ("block_v6_udp_5555", ("2001:db8:100::77", 5555)),
                ("block_v6_dns_udp", ("2001:db8:100::53", 53)),
            ]:
                payload = build_dns_query(f"s6{i}.example", i) if "dns" in name else f"{tag}-{name}-{i}".encode()
                try:
                    s6.sendto(payload, dst)
                    stats[name]["sent"] += 1
                except OSError as e:
                    stats[name][errno.errorcode.get(e.errno, str(e))] += 1
        if i % 5 == 0:
            stats["block_v4_tcp_80"][send_tcp_syn(socket.AF_INET, "198.51.100.77", 80, 0.08)] += 1
            if do_v6:
                stats["block_v6_tcp_80"][send_tcp_syn(socket.AF_INET6, "2001:db8:100::77", 80, 0.08)] += 1
        i += 1
        time.sleep(0.08)
    s4.close()
    if s6 is not None:
        s6.close()
    print(json.dumps({
        "mode": "stream",
        "tag": tag,
        "rounds": i,
        "stats": {k: dict(v) for k, v in stats.items()},
    }, indent=2), flush=True)


def main():
    mode = sys.argv[1]
    tag = sys.argv[2]
    count = float(sys.argv[3])
    dns_ip = sys.argv[4] if len(sys.argv) > 4 else "10.139.1.1"
    do_v6 = (sys.argv[5] == "1") if len(sys.argv) > 5 else True
    if mode == "steady":
        run_steady(tag, int(count), dns_ip, do_v6)
    elif mode == "stream":
        run_stream(tag, count, dns_ip, do_v6)
    else:
        raise SystemExit(f"unknown mode {mode}")


if __name__ == "__main__":
    main()
