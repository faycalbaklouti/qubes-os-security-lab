#!/usr/bin/env python3
import socket, subprocess, threading

subprocess.call(["ip", "addr", "add", "10.139.1.1/32", "dev", "lo"])
subprocess.call(["ip", "addr", "add", "198.51.100.7/32", "dev", "lo"])
subprocess.call(["nft", "flush", "chain", "ip", "qubes", "dnat-dns"])
subprocess.call(["nft", "add", "rule", "ip", "qubes", "custom-input", "accept"])

def dns_srv():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("10.139.1.1", 53))
    while True:
        q, addr = s.recvfrom(2048)
        if len(q) >= 12:
            ans = q[:2] + b"\x81\x80\x00\x01\x00\x01\x00\x00\x00\x00" + q[12:] + b"\xc0\x0c\x00\x01\x00\x01\x00\x00\x00\x3c\x00\x04" + socket.inet_aton("198.51.100.7")
            s.sendto(ans, addr)

def udp_echo():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("198.51.100.7", 9999))
    while True:
        d, addr = s.recvfrom(4096)
        s.sendto(b"ECHO:" + d, addr)

def http_srv():
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(("198.51.100.7", 8080))
    s.listen(8)
    while True:
        c, _ = s.accept()
        try:
            _ = c.recv(1024)
            c.sendall(b"HTTP/1.0 200 OK\r\nContent-Length: 8\r\n\r\nSMR_OK!\n")
        finally:
            c.close()

for fn in (dns_srv, udp_echo, http_srv):
    threading.Thread(target=fn, daemon=True).start()
print("net_responder_ready", flush=True)
threading.Event().wait()
