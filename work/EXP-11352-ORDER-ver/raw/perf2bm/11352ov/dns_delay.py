#!/usr/bin/python3 -u
import socket, struct, threading, time

DELAYS = {
    b"allow.example.com": (2.5, "203.0.113.10"),
    b"slowboot.example.com": (12.0, "203.0.113.10"),
    b"busy.example.com": (3.0, "203.0.113.10"),
}

def parse_qname(data, offset):
    labels = []
    while offset < len(data):
        ln = data[offset]
        if ln == 0:
            return b".".join(labels).lower(), offset + 1
        offset += 1
        labels.append(data[offset:offset+ln])
        offset += ln
    return b"", offset

def handle(sock, data, addr):
    if len(data) < 12:
        return
    tid = data[:2]
    qname, end = parse_qname(data, 12)
    qtype = struct.unpack("!H", data[end:end+2])[0] if end + 4 <= len(data) else 1
    print("%.3f DNS query from %s: %s qtype=%d" % (time.time(), addr, qname.decode("ascii", "replace"), qtype), flush=True)
    delay, ip = DELAYS.get(qname, (0.05, None))
    time.sleep(delay)
    question = data[12:end+4]
    if ip and qtype == 1:
        hdr = tid + struct.pack("!HHHHH", 0x8180, 1, 1, 0, 0)
        ans = b"\xc0\x0c" + struct.pack("!HHIH", 1, 1, 1, 4) + socket.inet_aton(ip)
        resp = hdr + question + ans
    elif ip and qtype == 28:
        hdr = tid + struct.pack("!HHHHH", 0x8180, 1, 0, 0, 0)
        resp = hdr + question
    else:
        hdr = tid + struct.pack("!HHHHH", 0x8183, 1, 0, 0, 0)
        resp = hdr + question
    sock.sendto(resp, addr)
    print("%.3f DNS replied to %s: %s qtype=%d (delay=%.1fs)" % (time.time(), addr, qname.decode("ascii", "replace"), qtype, delay), flush=True)

sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
sock.bind(("0.0.0.0", 53))
print("%.3f DNS responder ready on 0.0.0.0:53" % time.time(), flush=True)
while True:
    data, addr = sock.recvfrom(4096)
    threading.Thread(target=handle, args=(sock, data, addr), daemon=True).start()
