#!/usr/bin/python3
import selectors
import socket
import threading
import time

LOG = open("/root/dns-server.log", "a", buffering=1)
SERVERS = (("OLD", "192.0.2.53"), ("NEW", "198.51.100.53"))


def tcp_server(name, ip, port, tag):
    srv = socket.socket()
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((ip, port))
    srv.listen(8)
    while True:
        conn, peer = srv.accept()
        threading.Thread(target=tcp_conn, args=(name, conn, peer, tag), daemon=True).start()


def tcp_conn(name, conn, peer, tag):
    while True:
        data = conn.recv(100)
        if not data:
            break
        LOG.write(f"{time.time():.3f} {tag} {name} from {peer[0]}:{peer[1]} {data.decode(errors='replace')}\n")
        if tag == "TCP8080":
            conn.send(data)


sel = selectors.DefaultSelector()
for name, ip in SERVERS:
    udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    udp.bind((ip, 53))
    sel.register(udp, selectors.EVENT_READ, name)
    threading.Thread(target=tcp_server, args=(name, ip, 53, "TCP53"), daemon=True).start()
    threading.Thread(target=tcp_server, args=(name, ip, 8080, "TCP8080"), daemon=True).start()
while True:
    for key, _ in sel.select():
        data, peer = key.fileobj.recvfrom(4096)
        LOG.write(f"{time.time():.3f} UDP53 {key.data} from {peer[0]}:{peer[1]} len={len(data)}\n")
        key.fileobj.sendto(data[:2] + b"\x81\x80" + data[4:], peer)
