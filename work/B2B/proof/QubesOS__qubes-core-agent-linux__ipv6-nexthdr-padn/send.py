#!/usr/bin/python3
# send.py <count> <interval_s> [v6dst] : UDP to 198.51.100.77:53531 + one TCP SYN to :80 per round
# with v6dst: plain IPv6 UDP, IPv6 UDP with a PadN Destination Options header, same for TCP:80
import socket, sys, time
n = int(sys.argv[1]); iv = float(sys.argv[2])
v6 = sys.argv[3] if len(sys.argv) > 3 else None
PADN = b"\x00\x00\x01\x04\x00\x00\x00\x00"
def tcp(fam, dst, opts=None):
    s = socket.socket(fam, socket.SOCK_STREAM)
    if opts: s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, opts)
    s.setblocking(False)
    try: s.connect((dst, 80))
    except OSError: pass
    time.sleep(0.05); s.close()
for i in range(n):
    if v6 is None:
        u = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        try: u.sendto(b"b2b-probe-%d" % i, ("198.51.100.77", 53531))
        except OSError as e: print("udp", e)
        tcp(socket.AF_INET, "198.51.100.77")
    else:
        for tag, opts in (("plain", None), ("padn", PADN)):
            u = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
            if opts: u.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, opts)
            try: u.sendto(b"b2b-%s-%d" % (tag.encode(), i), (v6, 53531))
            except OSError as e: print("udp6", tag, e)
            tcp(socket.AF_INET6, v6, opts)
    time.sleep(iv)
print("sent", n, "rounds as uid", __import__("os").getuid())
