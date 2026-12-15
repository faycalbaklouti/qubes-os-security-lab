#!/usr/bin/python3
# throwaway lab "upstream DNS servers": OLD=192.0.2.53, NEW=198.51.100.53; log every query received
import selectors, socket, sys, time
log = open("/root/dns-server.log", "a", buffering=1)
sel = selectors.DefaultSelector()
for name, ip in (("OLD", "192.0.2.53"), ("NEW", "198.51.100.53")):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind((ip, 53))
    sel.register(s, selectors.EVENT_READ, name)
while True:
    for key, _ in sel.select():
        data, peer = key.fileobj.recvfrom(4096)
        log.write(f"{time.time():.3f} {key.data} from {peer[0]}:{peer[1]} len={len(data)}\n")
        # minimal reply so conntrack sees a two-way (ASSURED) flow
        key.fileobj.sendto(data[:2] + b"\x81\x80" + data[4:], peer)
