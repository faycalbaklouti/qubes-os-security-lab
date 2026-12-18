#!/usr/bin/python3 -u
import socket, struct, threading, time

NAMES = {
    b"fast.example.com": (0.05, "203.0.113.10", "2001:db8::10"),
    b"allow.example.com": (2.5, "203.0.113.10", "2001:db8::10"),
    b"busy.example.com": (3.0, "203.0.113.10", "2001:db8::10"),
    b"slowboot.example.com": (0.0, "203.0.113.10", "2001:db8::10"),
}
HOLD = {b"slowboot.example.com": 9.0}
first_seen = {}


def qname(data, off):
    labels = []
    while off < len(data):
        n = data[off]
        if n == 0:
            return b".".join(labels).lower(), off + 1
        off += 1
        labels.append(data[off:off + n])
        off += n
    return b"", off


def handle(sock, data, addr):
    if len(data) < 12:
        return
    name, end = qname(data, 12)
    if end + 4 > len(data):
        return
    qtype = struct.unpack("!H", data[end:end + 2])[0]
    delay, a, aaaa = NAMES.get(name, (0.0, None, None))
    if name in HOLD:
        now = time.time()
        if now - first_seen.get(name, (0, 0))[1] > 30:
            first_seen[name] = (now, now)
        first_seen[name] = (first_seen[name][0], now)
        if now - first_seen[name][0] < HOLD[name]:
            print("%.3f query %s type %d from %s, not answered (first %.0f s)" % (now, name.decode(), qtype, addr[0], HOLD[name]), flush=True)
            return
    print("%.3f query %s type %d from %s, answer in %.2f s" % (time.time(), name.decode("ascii", "replace"), qtype, addr[0], delay), flush=True)
    time.sleep(delay)
    question = data[12:end + 4]
    rdata = None
    if a and qtype == 1:
        rdata = socket.inet_aton(a)
    elif aaaa and qtype == 28:
        rdata = socket.inet_pton(socket.AF_INET6, aaaa)
    if rdata:
        resp = data[:2] + struct.pack("!HHHHH", 0x8180, 1, 1, 0, 0) + question
        resp += b"\xc0\x0c" + struct.pack("!HHIH", qtype, 1, 1, len(rdata)) + rdata
    elif a:
        resp = data[:2] + struct.pack("!HHHHH", 0x8180, 1, 0, 0, 0) + question
    else:
        resp = data[:2] + struct.pack("!HHHHH", 0x8183, 1, 0, 0, 0) + question
    sock.sendto(resp, addr)
    print("%.3f answered %s type %d" % (time.time(), name.decode("ascii", "replace"), qtype), flush=True)


sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
sock.bind(("0.0.0.0", 53))
print("%.3f responder ready" % time.time(), flush=True)
while True:
    data, addr = sock.recvfrom(4096)
    threading.Thread(target=handle, args=(sock, data, addr), daemon=True).start()
