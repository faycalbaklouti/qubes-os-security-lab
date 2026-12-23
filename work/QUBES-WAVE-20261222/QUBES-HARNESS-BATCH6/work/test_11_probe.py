import select
import socket
import struct

ETH_P_ARP = 0x0806
s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(ETH_P_ARP))
s.bind(("eth0", ETH_P_ARP))
mac = bytes.fromhex("00163e5e6c00")
res = {}
for tip in ("192.168.50.1", "10.137.0.89", "10.137.0.88"):
    pkt = struct.pack(
        "!6s6sHHHBBH6s4s6s4s",
        b"\xff" * 6, mac, ETH_P_ARP,
        1, 0x0800, 6, 4, 1,
        mac, socket.inet_aton("192.168.50.10"),
        b"\x00" * 6, socket.inet_aton(tip),
    )
    s.send(pkt)
    got = None
    while True:
        r, _, _ = select.select([s], [], [], 0.12)
        if not r:
            break
        f = s.recv(2048)
        if len(f) >= 42 and struct.unpack("!H", f[12:14])[0] == ETH_P_ARP and struct.unpack("!H", f[20:22])[0] == 2:
            spa = socket.inet_ntoa(f[28:32])
            if spa == tip:
                got = (spa, ":".join(f"{b:02x}" for b in f[22:28]))
                break
    res[tip] = got
s.close()
print(f"gw_192.168.50.1={res['192.168.50.1']} nonexist_10.137.0.89={res['10.137.0.89']} hidden_netvm_ip_10.137.0.88={res['10.137.0.88']}")
