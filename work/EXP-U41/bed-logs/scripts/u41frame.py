#!/usr/bin/python3
import os
import select
import socket
import struct
import sys
import time

ETH_P_ALL = 3
SOL_PACKET = 263
PACKET_AUXDATA = 8
PACKET_OUTGOING = 4
TP_STATUS_VLAN_VALID = 1 << 4
TEST_ETHERTYPE = 0x88B5


def vf_iface():
    for name in sorted(os.listdir("/sys/class/net")):
        drv = os.path.join("/sys/class/net", name, "device", "driver")
        if os.path.islink(drv) and os.path.basename(os.readlink(drv)) == "igbvf":
            return name
    sys.exit("no igbvf interface found")


def mac_bytes(text):
    return bytes.fromhex(text.replace(":", ""))


def mac_text(raw):
    return ":".join("%02x" % b for b in raw)


def own_mac(iface):
    with open(f"/sys/class/net/{iface}/address", encoding="ascii") as f:
        return f.read().strip()


def send(iface, dst, src, label, vlan):
    if src == "own":
        src = own_mac(iface)
    tag = b""
    if vlan is not None:
        tag = b"\x81\x00" + struct.pack("!H", vlan)
    payload = label.encode() + b"\0" * max(0, 46 - len(label))
    frame = mac_bytes(dst) + mac_bytes(src) + tag + struct.pack("!H", TEST_ETHERTYPE) + payload
    sock = socket.socket(socket.AF_PACKET, socket.SOCK_RAW)
    sock.bind((iface, 0))
    for _ in range(3):
        sock.send(frame)
        time.sleep(0.2)
    print(f"send: iface={iface} own={own_mac(iface)} dst={dst} src={src} vlan={vlan} label={label} x3", flush=True)


def sniff(iface, seconds, tag):
    sock = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(ETH_P_ALL))
    sock.bind((iface, 0))
    sock.setsockopt(SOL_PACKET, PACKET_AUXDATA, 1)
    print(f"{tag}: listening on {iface} mac={own_mac(iface)} for {seconds:g}s", flush=True)
    end = time.time() + seconds
    seen = 0
    while True:
        left = end - time.time()
        if left <= 0:
            break
        ready, _, _ = select.select([sock], [], [], left)
        if not ready:
            break
        data, anc, _flags, addr = sock.recvmsg(2048, 256)
        if addr[2] == PACKET_OUTGOING or len(data) < 18:
            continue
        vlan = None
        for level, ctype, cdata in anc:
            if level == SOL_PACKET and ctype == PACKET_AUXDATA and len(cdata) >= 20:
                status, _l, _s, _m, _n, tci, _tpid = struct.unpack("IIIHHHH", cdata[:20])
                if status & TP_STATUS_VLAN_VALID:
                    vlan = tci & 0xFFF
        ethertype = struct.unpack("!H", data[12:14])[0]
        offset = 14
        if ethertype == 0x8100:
            vlan = struct.unpack("!H", data[14:16])[0] & 0xFFF
            ethertype = struct.unpack("!H", data[16:18])[0]
            offset = 18
        if ethertype != TEST_ETHERTYPE:
            continue
        seen += 1
        label = data[offset:offset + 46].split(b"\0")[0].decode(errors="replace")
        print(f"{tag}: RECV dst={mac_text(data[0:6])} src={mac_text(data[6:12])} vlan={vlan} label={label}", flush=True)
    print(f"{tag}: done, {seen} test frame(s) received", flush=True)


def main():
    args = sys.argv[1:]
    mode = args.pop(0)
    iface = None
    if args and args[0] == "--iface":
        iface = args[1]
        args = args[2:]
    if iface is None:
        iface = vf_iface()
    if mode == "send":
        send(iface, args[0], args[1], args[2], int(args[3]) if len(args) > 3 else None)
    elif mode == "sniff":
        sniff(iface, float(args[0]), args[1])
    else:
        sys.exit(2)


main()
