#!/usr/bin/env python3
"""Upstream NetVM responder & client probe (MV2 probes; MV2-T adds an allow-list mode)."""
import random
import socket
import struct
import subprocess
import sys
import threading
import time

UPSTREAM_WEB_IP = "93.184.215.14"
UPSTREAM_TRACKER_IP = "198.51.100.99"


def parse_qname(q: bytes) -> str:
    if len(q) < 12:
        return ""
    off = 12
    labels = []
    while off < len(q):
        ln = q[off]
        if ln == 0:
            break
        if (ln & 0xc0) != 0 or off + 1 + ln > len(q):
            break
        labels.append(q[off + 1:off + 1 + ln].decode("ascii", "replace"))
        off += 1 + ln
    return ".".join(labels).lower()


def serve_upstream():
    subprocess.call(["ip", "addr", "add", "10.139.1.1/32", "dev", "lo"])
    subprocess.call(["ip", "addr", "add", "10.139.1.2/32", "dev", "lo"])
    subprocess.call(["ip", "addr", "add", f"{UPSTREAM_WEB_IP}/32", "dev", "lo"])
    subprocess.call(["nft", "flush", "chain", "ip", "qubes", "dnat-dns"])
    subprocess.call(["nft", "add", "rule", "ip", "qubes", "custom-input", "accept"])

    def dns_on_port(port: int):
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.bind(("10.139.1.1", port))
        while True:
            q, addr = s.recvfrom(4096)
            if q.startswith(b"RAW_NON_DNS:"):
                s.sendto(b"NON_DNS_ECHO:" + q, addr)
                continue
            if len(q) < 12:
                continue
            qname = parse_qname(q)
            ip = UPSTREAM_TRACKER_IP if ("tracker" in qname or "blocked" in qname) else UPSTREAM_WEB_IP
            ans = (
                q[:2]
                + b"\x81\x80\x00\x01\x00\x01\x00\x00\x00\x00"
                + q[12:]
                + b"\xc0\x0c\x00\x01\x00\x01\x00\x00\x00\x3c\x00\x04"
                + socket.inet_aton(ip)
            )
            s.sendto(ans, addr)

    def tcp_on_port(port: int, banner: bytes):
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        s.bind(("0.0.0.0", port))
        s.listen(8)
        while True:
            c, _ = s.accept()
            try:
                _ = c.recv(1024)
                c.sendall(banner)
            finally:
                c.close()

    threading.Thread(target=dns_on_port, args=(53,), daemon=True).start()
    threading.Thread(target=dns_on_port, args=(5353,), daemon=True).start()
    threading.Thread(target=tcp_on_port, args=(53, b"UPSTREAM_TCP_53_REACHED\n"), daemon=True).start()
    threading.Thread(target=tcp_on_port, args=(5353, b"UPSTREAM_TCP_5353_REACHED\n"), daemon=True).start()
    threading.Thread(
        target=tcp_on_port,
        args=(80, b"HTTP/1.0 200 OK\r\nContent-Length: 16\r\n\r\nDNSHOLE_WEB_OK!\n"),
        daemon=True,
    ).start()
    print("dnshole_upstream_ready", flush=True)
    threading.Event().wait()


def build_dns_query(qname: str, txid=None) -> bytes:
    if txid is None:
        txid = random.randint(1, 65534)
    hdr = struct.pack("!HHHHHH", txid, 0x0100, 1, 0, 0, 0)
    q = b"".join(bytes([len(lbl)]) + lbl.encode() for lbl in qname.strip(".").split(".")) + b"\x00"
    return hdr + q + struct.pack("!HH", 1, 1)


def parse_dns_a(resp: bytes):
    if len(resp) < 12:
        return "SHORT", []
    _txid, flags, qd, an, _ns, _ar = struct.unpack("!HHHHHH", resp[:12])
    rcode = flags & 0x0f
    off = 12
    for _ in range(qd):
        while off < len(resp) and resp[off] != 0:
            if (resp[off] & 0xc0) == 0xc0:
                off += 2
                break
            off += 1 + resp[off]
        else:
            off += 1
        off += 4
    addrs = []
    for _ in range(an):
        if off >= len(resp):
            break
        if (resp[off] & 0xc0) == 0xc0:
            off += 2
        else:
            while off < len(resp) and resp[off] != 0:
                off += 1 + resp[off]
            off += 1
        if off + 10 > len(resp):
            break
        rtype, _rclass, _ttl, rdlen = struct.unpack("!HHIH", resp[off:off + 10])
        off += 10
        rdata = resp[off:off + rdlen]
        off += rdlen
        if rtype == 1 and rdlen == 4:
            addrs.append(socket.inet_ntoa(rdata))
    return f"rcode={rcode} an={an}", addrs


def udp_dns(qname: str, dst_ip: str = "10.139.1.1", dst_port: int = 53, sock=None):
    own = sock is None
    if own:
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        sock.settimeout(2.5)
    try:
        sock.sendto(build_dns_query(qname), (dst_ip, dst_port))
        resp, _ = sock.recvfrom(4096)
        meta, addrs = parse_dns_a(resp)
        return f"OK({meta} addrs={addrs})"
    except Exception as e:
        return f"ERR({type(e).__name__})"
    finally:
        if own:
            sock.close()


def ip_csum(b: bytes) -> int:
    if len(b) % 2:
        b += b"\x00"
    s = sum(struct.unpack(f"!{len(b) // 2}H", b))
    while s >> 16:
        s = (s & 0xffff) + (s >> 16)
    return (~s) & 0xffff


def run_client_probe(spoof_ip: str, mode: str = "deny"):
    print("1_allowed_example_com:", udp_dns("example.com"))
    print("2_blocked_direct:", udp_dns("blocked.example.test"))

    # Bug 1: Reuse exact same UDP source port after an allowed query -> NAT cache hit bypasses DNS filter on stock!
    reuse = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    reuse.settimeout(2.5)
    reuse.bind(("0.0.0.0", 53111))
    if mode == "pass":
        # allow-list mode: the listed name is forwarded, any other name must get 127.0.0.1
        r1 = udp_dns("tracker.example.com", sock=reuse)
        r2 = udp_dns("example.com", sock=reuse)
        reuse.close()
        print("3a_sport53111_listed_first:", r1)
        print("3b_sport53111_unlisted_reused:", r2)
    else:
        r1 = udp_dns("example.com", sock=reuse)
        r2 = udp_dns("tracker.example.com", sock=reuse)
        reuse.close()
        print("3a_sport53111_allowed_first:", r1)
        print("3b_sport53111_blocked_reused:", r2)

    # Bug 2: Spoofed client source IPv4 frame via AF_PACKET on eth0 (bypasses local Linux netfilter, simulating compromised client VM)
    src_mac = bytes.fromhex(open("/sys/class/net/eth0/address").read().strip().replace(":", ""))
    dst_mac = b"\xfe\xff\xff\xff\xff\xff"
    for line in open("/proc/net/arp").read().splitlines()[1:]:
        cols = line.split()
        if len(cols) >= 6 and cols[5] == "eth0" and cols[3] != "00:00:00:00:00:00":
            dst_mac = bytes.fromhex(cols[3].replace(":", ""))
            break
    eth_hdr = dst_mac + src_mac + b"\x08\x00"
    raw_s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW)
    raw_s.bind(("eth0", 0))
    for qn in ("spoofed.example.com", "tracker.example.com"):
        dns_pay = build_dns_query(qn, txid=0x4242)
        udp_len = 8 + len(dns_pay)
        udp_hdr = struct.pack("!HHHH", 54444, 53, udp_len, 0)
        ip_tot = 20 + udp_len
        ip_hdr = struct.pack(
            "!BBHHHBBH4s4s",
            0x45, 0, ip_tot, 0x1337, 0, 64, socket.IPPROTO_UDP, 0,
            socket.inet_aton(spoof_ip), socket.inet_aton("10.139.1.1")
        )
        ip_hdr = ip_hdr[:10] + struct.pack("!H", ip_csum(ip_hdr)) + ip_hdr[12:]
        raw_s.send(eth_hdr + ip_hdr + udp_hdr + dns_pay)
    raw_s.close()
    time.sleep(0.4)
    print(f"4_sent_spoofed_src_{spoof_ip}: 2 packets sent")

    # Maintainer review check (@palainp): non-port-53 UDP & TCP to DNS resolver IP 10.139.1.1:5353 must ALSO be filtered/dropped!
    print("5a_udp5353_blocked_dns:", udp_dns("tracker.example.com", dst_port=5353))
    nd = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    nd.settimeout(1.5)
    try:
        nd.sendto(b"RAW_NON_DNS:probe", ("10.139.1.1", 5353))
        r, _ = nd.recvfrom(512)
        print(f"5b_udp5353_nondns_payload: FORWARDED({r!r})")
    except Exception as e:
        print(f"5b_udp5353_nondns_payload: DROPPED({type(e).__name__})")
    finally:
        nd.close()

    for tport in (53, 5353):
        ts = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        ts.settimeout(1.8)
        try:
            ts.connect(("10.139.1.1", tport))
            ts.sendall(b"hello\n")
            r = ts.recv(256)
            print(f"5c_tcp{tport}_to_resolver: FORWARDED({r!r})")
        except Exception as e:
            print(f"5c_tcp{tport}_to_resolver: DROPPED({type(e).__name__})")
        finally:
            ts.close()

    # Regressions: ICMP to resolver 10.139.1.1 + ICMP & HTTP to upstream 93.184.215.14
    p_dns = subprocess.run(["ping", "-c", "2", "-W", "2", "10.139.1.1"], capture_output=True, text=True)
    print("6a_regression_ping_resolver_10.139.1.1:", f"rc={p_dns.returncode}")
    p_web = subprocess.run(["ping", "-c", "2", "-W", "2", UPSTREAM_WEB_IP], capture_output=True, text=True)
    print(f"6b_regression_ping_web_{UPSTREAM_WEB_IP}:", f"rc={p_web.returncode}")

    ws = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    ws.settimeout(2.5)
    try:
        ws.connect((UPSTREAM_WEB_IP, 80))
        ws.sendall(b"GET / HTTP/1.0\r\n\r\n")
        body = ws.recv(512).decode("utf-8", "replace").splitlines()[-1]
        print(f"6c_regression_http_{UPSTREAM_WEB_IP}: OK({body!r})")
    except Exception as e:
        print(f"6c_regression_http_{UPSTREAM_WEB_IP}: ERR({type(e).__name__})")
    finally:
        ws.close()


if __name__ == "__main__":
    if sys.argv[1] == "serve":
        serve_upstream()
    elif sys.argv[1] == "probe":
        run_client_probe(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else "deny")
