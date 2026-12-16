import socket
import threading
import sys


def tcp_srv(family, addr, port):
    s = socket.socket(family, socket.SOCK_STREAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if family == socket.AF_INET6:
        s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 1)
    s.bind((addr, port))
    s.listen(64)
    while True:
        try:
            conn, _ = s.accept()
            try:
                conn.settimeout(0.5)
                conn.recv(256)
                conn.sendall(b"TST-OK-TCP\n")
            except OSError:
                pass
            finally:
                conn.close()
        except OSError:
            pass


def udp_srv(family, addr, port):
    s = socket.socket(family, socket.SOCK_DGRAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if family == socket.AF_INET6:
        s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 1)
    s.bind((addr, port))
    while True:
        try:
            data, peer = s.recvfrom(2048)
            if port == 53 and len(data) >= 12:
                resp = data[:2] + b"\x81\x80" + data[4:6] + b"\x00\x00\x00\x00\x00\x00" + data[12:]
                s.sendto(resp, peer)
            else:
                s.sendto(b"TST-OK-UDP:" + data[:32], peer)
        except OSError:
            pass


def main():
    binds = [
        (tcp_srv, socket.AF_INET, "203.0.113.10", 8080),
        (udp_srv, socket.AF_INET, "203.0.113.10", 9999),
        (udp_srv, socket.AF_INET, "10.139.1.1", 53),
        (tcp_srv, socket.AF_INET, "10.139.1.1", 53),
        (tcp_srv, socket.AF_INET6, "2001:db8:113::10", 8080),
        (udp_srv, socket.AF_INET6, "2001:db8:113::10", 9999),
    ]
    for fn, fam, addr, port in binds:
        t = threading.Thread(target=fn, args=(fam, addr, port), daemon=True)
        t.start()
    print("TST_UPLINK_SRV_READY", flush=True)
    threading.Event().wait()


if __name__ == "__main__":
    main()
