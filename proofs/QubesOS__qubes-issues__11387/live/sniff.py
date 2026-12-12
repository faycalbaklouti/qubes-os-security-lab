# Minimal packet capture (tcpdump is not installed in the test template): AF_PACKET on all
# interfaces, prints one line per IPv4 packet and writes a pcap (LINKTYPE_LINUX_SLL) file.
import socket, struct, sys, time
dur = float(sys.argv[1]); out = sys.argv[2]
s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.ntohs(0x0003))
s.settimeout(0.5)
f = open(out, 'wb'); f.write(struct.pack('<IHHiIII', 0xa1b2c3d4, 2, 4, 0, 0, 65535, 113)); f.flush()
end = time.time() + dur
while time.time() < end:
    try:
        data, addr = s.recvfrom(65535)
    except socket.timeout:
        continue
    ifname, proto, pkttype = addr[0], addr[1], addr[2]
    ts = time.time()
    sll = struct.pack('>HHH8sH', pkttype, 1, 6, addr[4][:6].ljust(8, b'\0'), proto)
    payload = data[14:] if len(data) >= 14 else data
    rec = sll + payload
    f.write(struct.pack('<IIII', int(ts), int((ts % 1) * 1e6), len(rec), len(rec)) + rec); f.flush()
    if proto != 0x0800 or len(payload) < 20:
        continue
    ihl = (payload[0] & 15) * 4; p = payload[9]
    src = socket.inet_ntoa(payload[12:16]); dst = socket.inet_ntoa(payload[16:20])
    extra = ''
    if p == 1 and len(payload) > ihl: extra = 'ICMP type %d' % payload[ihl]
    elif p == 6 and len(payload) >= ihl + 14: extra = 'TCP dport %d flags 0x%02x' % (struct.unpack('>H', payload[ihl+2:ihl+4])[0], payload[ihl+13])
    elif p == 17 and len(payload) >= ihl + 4: extra = 'UDP dport %d' % struct.unpack('>H', payload[ihl+2:ihl+4])[0]
    print('%s %s %s %s > %s %s' % (time.strftime('%H:%M:%S', time.gmtime(ts)), ifname, {0:'in',4:'out'}.get(pkttype, pkttype), src, dst, extra), flush=True)
