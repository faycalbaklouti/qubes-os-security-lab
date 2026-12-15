import socket
import struct
import sys

arm, who = sys.argv[1], sys.argv[2]
udp_port, tcp_port = (5555, 80) if who == "root" else (5556, 81)


def dns_query(name):
    header = struct.pack("!HHHHHH", 0x5959, 0x0100, 1, 0, 0, 0)
    labels = b"".join(bytes([len(p)]) + p.encode() for p in name.split("."))
    return header + labels + b"\x00" + struct.pack("!HH", 1, 1)


probes = [
    ("udp", ("198.51.100.77", udp_port), f"{arm}-{who}-gw-udp".encode()),
    ("udp", ("198.51.100.53", 53), dns_query(f"{arm}-{who}.gwleak.example")),
    ("tcp", ("198.51.100.77", tcp_port), b""),
]
for attempt in range(3):
    for proto, dst, payload in probes:
        kind = f"{proto}:{dst[0]}:{dst[1]}"
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM if proto == "udp" else socket.SOCK_STREAM)
        s.settimeout(1.0)
        try:
            if proto == "udp":
                s.sendto(payload, dst)
                print(who, attempt, kind, "sent")
            else:
                s.connect(dst)
                print(who, attempt, kind, "connected")
        except OSError as e:
            print(who, attempt, kind, type(e).__name__, e.errno, e.strerror)
        finally:
            s.close()
