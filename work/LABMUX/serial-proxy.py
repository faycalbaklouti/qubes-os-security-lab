#!/usr/bin/env python3
"""ssh ProxyCommand for a dom0 sshd that runs as `sshd -i` on a virtio-serial port.

The port is a byte pipe with no connection boundaries: bytes left from an earlier
client's session reach the next client, and a banner written while no client was
connected is lost. So: drop everything until a fresh "SSH-2.0-" banner line, and hold
back the client's own bytes until then, so the new sshd sees a clean handshake.

usage: serial-proxy.py <unix-socket>
"""
import os
import select
import socket
import sys

sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
sock.connect(sys.argv[1])
sfd, ifd, ofd = sock.fileno(), 0, 1
pending = b""          # client bytes held until the server banner is seen
srvbuf = b""
seen_banner = False
stdin_open = True

while True:
    rl = [sfd] + ([ifd] if stdin_open else [])
    r, _, _ = select.select(rl, [], [])
    if sfd in r:
        data = sock.recv(65536)
        if not data:
            break
        if seen_banner:
            os.write(ofd, data)
        else:
            srvbuf = (srvbuf + data)[-65536:]
            i = srvbuf.find(b"SSH-2.0-")
            if i >= 0:
                seen_banner = True
                os.write(ofd, srvbuf[i:])
                srvbuf = b""
                if pending:
                    sock.sendall(pending)
                    pending = b""
    if stdin_open and ifd in r:
        data = os.read(ifd, 65536)
        if not data:
            if not seen_banner:
                break           # client gone before the handshake: free the port
            stdin_open = False
            sock.shutdown(socket.SHUT_WR)
            continue
        if seen_banner:
            sock.sendall(data)
        else:
            pending += data
