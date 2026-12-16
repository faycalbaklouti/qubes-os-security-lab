#!/usr/bin/env python3
import socket, struct, sys, time, select

ifname = sys.argv[1]
guest_mac = bytes.fromhex(sys.argv[2].replace(":", "")) if len(sys.argv) > 2 else b"\x00\x16\x3e\x5e\x6c\x00"

def ip_csum(data):
    if len(data) % 2: data += b"\x00"
    s = sum(struct.unpack(f"!{len(data)//2}H", data))
    s = (s >> 16) + (s & 0xffff)
    s += (s >> 16)
    return (~s) & 0xffff

def make_dhcp_discover(xid, vlan_depth, chaddr=guest_mac):
    bootp = bytearray(240)
    bootp[0] = 1
    bootp[1] = 1
    bootp[2] = 6
    struct.pack_into("!I", bootp, 4, xid)
    struct.pack_into("!H", bootp, 10, 0x8000)
    bootp[28:34] = chaddr
    struct.pack_into("!I", bootp, 236, 0x63825363)
    opts = b"\x35\x01\x01\xff"
    udp_payload = bytes(bootp) + opts
    udp_len = 8 + len(udp_payload)
    udp_hdr = struct.pack("!HHHH", 68, 67, udp_len, 0)
    ip_len = 20 + udp_len
    ip_hdr = bytearray(struct.pack("!BBHHHBBH4s4s",
        0x45, 0, ip_len, 0x1234, 0, 64, 17, 0,
        b"\x00\x00\x00\x00", b"\xff\xff\xff\xff"))
    struct.pack_into("!H", ip_hdr, 10, ip_csum(bytes(ip_hdr)))
    l3 = bytes(ip_hdr) + udp_hdr + udp_payload
    dst_mac = b"\xff\xff\xff\xff\xff\xff"
    src_mac = b"\x02\x31\x00\x00\x00\x01"
    eth = dst_mac + src_mac + (b"\x81\x00\x00\x00" * vlan_depth) + b"\x08\x00"
    return eth + l3

s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0003))
s.bind((ifname, 0))
s.setblocking(False)

while True:
    r, _, _ = select.select([s], [], [], 0.05)
    if not r: break
    s.recv(65535)

try:
    rc_short = s.send(b"\xff\xff\xff\xff\xff\xff")
    print(f"short_6byte_send: sent={rc_short}")
except OSError as e:
    print(f"short_6byte_send: rejected errno={e.errno} ({e.strerror})")

cases = [
    ("depth0_pre",   0x31000000, 0),
    ("depth2_ok",    0x31000002, 2),
    ("depth8_edge",  0x31000008, 8),
    ("depth9_drop",  0x31000009, 9),
    ("depth12_cve",  0x3100000c, 12),
    ("depth0_post",  0x310000ff, 0),
]

for label, xid, depth in cases:
    pkt = make_dhcp_discover(xid, depth)
    s.send(pkt)
    got_offer = False
    yiaddr = None
    deadline = time.time() + 2.2
    while time.time() < deadline:
        r, _, _ = select.select([s], [], [], 0.15)
        if not r: continue
        buf = s.recv(65535)
        if len(buf) < 14 + 20 + 8 + 240: continue
        eth_proto = struct.unpack_from("!H", buf, 12)[0]
        off = 14
        while eth_proto in (0x8100, 0x88a8) and len(buf) >= off + 4:
            eth_proto = struct.unpack_from("!H", buf, off + 2)[0]
            off += 4
        if eth_proto != 0x0800: continue
        ihl = (buf[off] & 0x0f) * 4
        if buf[off + 9] != 17: continue
        uoff = off + ihl
        sport, dport = struct.unpack_from("!HH", buf, uoff)
        if sport != 67 or dport != 68: continue
        boff = uoff + 8
        op = buf[boff]
        rx_xid = struct.unpack_from("!I", buf, boff + 4)[0]
        if op == 2 and rx_xid == xid:
            got_offer = True
            yiaddr = socket.inet_ntoa(buf[boff + 16 : boff + 20])
            break
    print(f"case={label:<12} depth={depth:<2} xid=0x{xid:08x} frame_len={len(pkt)} got_offer={got_offer} yiaddr={yiaddr}")
