#!/usr/bin/python3 -u
import socket, struct, sys, time

s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(3))
out = sys.stdout
out.write("start %.3f\n" % time.time())
out.flush()
while True:
    frame, addr = s.recvfrom(65535)
    ifname, proto, pkttype = addr[0], addr[1], addr[2]
    if not ifname.startswith("vif") or pkttype == 4:
        continue
    if proto == 0x0800 and len(frame) >= 34:
        ihl = (frame[14] & 15) * 4
        ipproto = frame[23]
        src = socket.inet_ntoa(frame[26:30])
        dst = socket.inet_ntoa(frame[30:34])
        l4 = 14 + ihl
        if ipproto == 17 and len(frame) >= l4 + 8:
            dport = struct.unpack("!H", frame[l4 + 2:l4 + 4])[0]
            payload = frame[l4 + 8:]
            if payload.startswith(b"F2F "):
                out.write("%s udp4 %s>%s:%d %s\n" % (ifname, src, dst, dport, payload.decode("ascii", "replace")))
                out.flush()
        elif ipproto == 6 and len(frame) >= l4 + 14:
            dport = struct.unpack("!H", frame[l4 + 2:l4 + 4])[0]
            flags = frame[l4 + 13]
            if dst == "198.51.100.77" and dport == 80 and (flags & 0x02) and not (flags & 0x10):
                out.write("%s tcpsyn4 %s>%s:%d SYN\n" % (ifname, src, dst, dport))
                out.flush()
    elif proto == 0x86DD and len(frame) >= 62:
        if frame[20] == 17:
            src = socket.inet_ntop(socket.AF_INET6, frame[22:38])
            dst = socket.inet_ntop(socket.AF_INET6, frame[38:54])
            dport = struct.unpack("!H", frame[56:58])[0]
            payload = frame[62:]
            if payload.startswith(b"F2F "):
                out.write("%s udp6 %s>[%s]:%d %s\n" % (ifname, src, dst, dport, payload.decode("ascii", "replace")))
                out.flush()
