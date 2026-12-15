#!/usr/bin/python3 -u
import socket, struct, sys, time

s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(3))
out = sys.stdout
out.write("start wall=%.3f boot=%.3f\n" % (time.time(), time.clock_gettime(time.CLOCK_BOOTTIME)))
out.flush()
while True:
    frame, addr = s.recvfrom(65535)
    ifname, proto, pkttype = addr[0], addr[1], addr[2]
    if not ifname.startswith("vif") or pkttype == 4:
        continue
    now = time.time()
    bt = time.clock_gettime(time.CLOCK_BOOTTIME)
    if proto == 0x0800 and len(frame) >= 34:
        ihl = (frame[14] & 15) * 4
        ipproto = frame[23]
        src = socket.inet_ntoa(frame[26:30])
        dst = socket.inet_ntoa(frame[30:34])
        l4 = 14 + ihl
        if ipproto == 17 and len(frame) >= l4 + 8:
            sport, dport = struct.unpack("!HH", frame[l4:l4+4])
            payload = frame[l4+8:]
            if payload.startswith(b"V11352 "):
                out.write("%.3f %.3f %s udp4 %s:%d>%s:%d %s\n" % (now, bt, ifname, src, sport, dst, dport, payload.decode("ascii", "replace")))
                out.flush()
        elif ipproto == 6 and len(frame) >= l4 + 14:
            sport, dport = struct.unpack("!HH", frame[l4:l4+4])
            flags = frame[l4+13]
            if dst == "198.51.100.77" and dport == 80 and (flags & 0x02) and not (flags & 0x10):
                out.write("%.3f %.3f %s tcpsyn4 %s:%d>%s:%d\n" % (now, bt, ifname, src, sport, dst, dport))
                out.flush()
    elif proto == 0x86DD and len(frame) >= 54:
        nexthdr = frame[20]
        src = socket.inet_ntop(socket.AF_INET6, frame[22:38])
        dst = socket.inet_ntop(socket.AF_INET6, frame[38:54])
        l4 = 54
        if nexthdr == 17 and len(frame) >= l4 + 8:
            sport, dport = struct.unpack("!HH", frame[l4:l4+4])
            payload = frame[l4+8:]
            if payload.startswith(b"V11352 "):
                out.write("%.3f %.3f %s udp6 [%s]:%d>[%s]:%d %s\n" % (now, bt, ifname, src, sport, dst, dport, payload.decode("ascii", "replace")))
                out.flush()
