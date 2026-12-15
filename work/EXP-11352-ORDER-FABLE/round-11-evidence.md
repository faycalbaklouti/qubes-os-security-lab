# Round 11 evidence: verbatim excerpts behind the round-10 README changes

## tools/sniff.py (lines 1-57, as published in the proof folder)

```
#!/usr/bin/python3 -u
"""start-up-and-shutdown sniffer, runs as root in the upstream qube (the firewall qube's net qube).

Based on the earlier-proof sniffer. It reads every frame that arrives from a
downstream qube (interface vif*) on an AF_PACKET socket, which sees packets
before netfilter, so a packet counts as "got through the firewall qube" as soon
as it reaches this qube. One line per probe packet; other IPv4 packets are
summed per second and protocol ("other" lines), for the stress test.

line: <wall clock here> <boottime here> <interface> <kind> <src:port>dst:port> [payload]
"""
import socket
import struct
import sys
import time

s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(3))  # ETH_P_ALL
out = sys.stdout
out.write("start wall=%.3f boot=%.3f\n" % (time.time(), time.clock_gettime(time.CLOCK_BOOTTIME)))
out.flush()
other = {}
other_sec = int(time.time())
while True:
    frame, addr = s.recvfrom(65535)
    ifname, proto, pkttype = addr[0], addr[1], addr[2]
    if not ifname.startswith("vif") or pkttype == 4:  # 4 = PACKET_OUTGOING
        continue
    now = time.time()
    if int(now) != other_sec and other:
        for (ifn, ipp), n in sorted(other.items()):
            out.write("%.3f other %s proto=%d count=%d sec=%d\n" % (now, ifn, ipp, n, other_sec))
        out.flush()
        other = {}
    other_sec = int(now)
    if proto != 0x0800 or len(frame) < 34:
        continue
    ihl = (frame[14] & 15) * 4
    ipproto = frame[23]
    src = socket.inet_ntoa(frame[26:30])
    dst = socket.inet_ntoa(frame[30:34])
    l4 = 14 + ihl
    line = None
    if ipproto == 17 and len(frame) >= l4 + 8:
        sport, dport = struct.unpack("!HH", frame[l4:l4 + 4])
        payload = frame[l4 + 8:]
        if payload.startswith(b"O352 "):
            line = "udp %s:%d>%s:%d %s" % (src, sport, dst, dport, payload.decode("ascii", "replace"))
    elif ipproto == 6 and len(frame) >= l4 + 14:
        sport, dport = struct.unpack("!HH", frame[l4:l4 + 4])
        flags = frame[l4 + 13]
        if dst == "198.51.100.77" and dport == 80 and flags & 0x02 and not flags & 0x10:
            line = "tcpsyn %s:%d>%s:%d" % (src, sport, dst, dport)
    if line is None:
        other[(ifname, ipproto)] = other.get((ifname, ipproto), 0) + 1
        continue
    out.write("%.3f %.3f %s %s\n" % (now, time.clock_gettime(time.CLOCK_BOOTTIME), ifname, line))
    out.flush()
```

## tools/stress.py (lines 60-99)

```
while time.time() < end:
    rnd += 1
    for proto in range(256):
        if proto in (6, 17):
            continue
        for dst in (FORBIDDEN, ALLOWED):
            pl = os.urandom(16)
            try:
                raw.sendto(ip_hdr(src_ip, dst, proto, len(pl), rnd) + pl, (dst, 0))
                bump("ipproto")
            except OSError:
                bump("ipproto-err")
    for spoof in ("10.137.0.250", "192.0.2.1", gw, "127.0.0.1"):
        pl = struct.pack("!HHHH", 4444, 53531, 8, 0)
        try:
            raw.sendto(ip_hdr(spoof, FORBIDDEN, 17, len(pl), rnd) + pl, (FORBIDDEN, 0))
            bump("spoofed")
        except OSError:
            bump("spoofed-err")
    for frag in (0x2000, 0x2001, 0x0001, 0x1fff, 0x4000 | 0x2000):
        pl = os.urandom(24)
        try:
            raw.sendto(ip_hdr(src_ip, FORBIDDEN, 17, len(pl), rnd, frag) + pl, (FORBIDDEN, 0))
            bump("fragment")
        except OSError:
            bump("fragment-err")
    u = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        u.sendto(os.urandom(3000), (FORBIDDEN, 53531))
        bump("big-udp")
    except OSError:
        bump("big-udp-err")
    for dport in random.sample(range(1, 65535), 400):
        try:
            u.sendto(b"x", (ALLOWED, dport))
            u.sendto(b"x", (FORBIDDEN, dport))
            bump("udp-flows", 2)
        except OSError:
            bump("udp-flows-err")
    u.close()
```

## runs/A5-fail-once-d0/fw-end.txt (row 8, journal lines 43-54)

```
2026-12-14T14:19:20.355287+00:00 firewall systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
2026-12-14T14:19:20.355354+00:00 firewall systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
2026-12-14T14:19:20.357612+00:00 firewall systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
2026-12-14T14:19:20.358441+00:00 firewall systemd[1]: Finished qubes-network-uplink@eth0.service - Qubes network uplink (eth0) setup.
2026-12-14T14:19:20.361406+00:00 firewall systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
2026-12-14T14:19:20.425576+00:00 firewall network-proxy-setup.sh[694]: Failed to read /qubes-netvm-gateway6
2026-12-14T14:19:20.426881+00:00 firewall systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
2026-12-14T14:19:20.455371+00:00 firewall systemd[1]: Starting qubes-qrexec-agent.service - Qubes remote exec agent...
2026-12-14T14:19:20.479988+00:00 firewall systemd[1]: Started qubes-qrexec-agent.service - Qubes remote exec agent.
2026-12-14T14:19:25.605510+00:00 firewall systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
2026-12-14T14:19:25.606885+00:00 firewall systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
2026-12-14T14:19:25.649090+00:00 firewall systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
```

## Row 16 counters (runs/E1-stress-1/stress-out.txt and runs/E1-stress-2/stress-out.txt)

```
rounds=613 gw=10.137.0.15 src=10.137.0.24 big-udp=613 dns=2452 ethernet=2452 fragment=3065 ipproto=311404 spoofed=2452 tcp-flags=12873 udp-flows=490400
rounds=620 gw=10.137.0.15 src=10.137.0.24 big-udp=620 dns=2480 ethernet=2480 fragment=3100 ipproto=314960 spoofed=2480 tcp-flags=13020 udp-flows=496000
```

613 x 254 protocol numbers x 2 destinations = 311,404; 613 x 400 ports x 2 datagrams = 490,400.

## Earlier proof, pcap comparison (one of 29 files at c890846c)

proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/runs-second-lab/f2-stock-always-1/pcap-check.txt:

```
f2-stock-always-1: upstream.pcap 129070 bytes, link type 276, 1631 packets (1631 probe packets, 0 others), sha256 25225c994b870d57437dadf73f98654fb748d236f2e9f2bee36f8729a6082ea3; arrivals.log 1664 probe packets. In both records: 1631; only in the pcap: 0; only in the log: 33 (33 of them at or after the pcap's last round, sequence 1165, i.e. captured after the pcap was copied). RECORDS AGREE
```
