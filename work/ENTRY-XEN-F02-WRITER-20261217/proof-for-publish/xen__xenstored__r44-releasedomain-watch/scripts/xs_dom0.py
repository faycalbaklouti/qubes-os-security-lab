#!/usr/bin/python3
"""Ask xenstored over its dom0 Unix socket: get-perms NODE | set-perms NODE PERM..."""
import socket
import struct
import sys

XS_GET_PERMS, XS_SET_PERMS, XS_ERROR = 3, 14, 16


def recv_exact(sock, n):
    data = b""
    while len(data) < n:
        chunk = sock.recv(n - len(data))
        if not chunk:
            raise EOFError("xenstored closed the socket")
        data += chunk
    return data


def request(mtype, *args):
    payload = b"".join(a.encode() + b"\0" for a in args)
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.connect("/run/xenstored/socket")
        sock.sendall(struct.pack("<IIII", mtype, 1, 0, len(payload)) + payload)
        rtype, _, _, length = struct.unpack("<IIII", recv_exact(sock, 16))
        return rtype, recv_exact(sock, length).replace(b"\0", b" ").decode().strip()


op, node, *perms = sys.argv[1:]
rtype, body = request({"get-perms": XS_GET_PERMS, "set-perms": XS_SET_PERMS}[op], node, *perms)
print(f"dom0 {op} {node} {' '.join(perms)}".rstrip() + f": {'error ' if rtype == XS_ERROR else ''}{body}")
