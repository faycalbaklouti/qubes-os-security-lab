import select
import socket
import sys

socks = []
for port in (8888, 9999):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("198.51.100.99", port))
    socks.append(s)
log = open(sys.argv[1], "a", buffering=1)
while True:
    for s in select.select(socks, [], [])[0]:
        data, src = s.recvfrom(200)
        port = s.getsockname()[1]
        log.write(f"HIT port={port} from={src[0]}:{src[1]} payload={data!r}\n")
        s.sendto(f"ACK_{port}".encode(), src)
