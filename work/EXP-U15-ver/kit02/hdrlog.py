#!/usr/bin/env python3
"""Tiny HTTP listener standing in for a third-party proxy: logs the request line and the decoded
Proxy-Authorization header of every request it gets, answers 200. usage: hdrlog.py PORT LOGFILE"""
import base64, socket, sys
port, logf = int(sys.argv[1]), sys.argv[2]
srv = socket.socket(); srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(("127.0.0.1", port)); srv.listen(16)
while True:
    c, _ = srv.accept()
    c.settimeout(5)
    data = b""
    try:
        while b"\r\n\r\n" not in data and len(data) < 65536:
            chunk = c.recv(4096)
            if not chunk:
                break
            data += chunk
    except OSError:
        pass
    lines = data.decode("latin-1").split("\r\n")
    auth = "none"
    for l in lines[1:]:
        if l.lower().startswith("proxy-authorization:"):
            v = l.split(":", 1)[1].strip()
            auth = v
            if v.lower().startswith("basic "):
                try:
                    auth = "Basic -> " + base64.b64decode(v[6:]).decode("latin-1")
                except Exception:
                    pass
    with open(logf, "a") as f:
        f.write("request=%r proxy-authorization=%r\n" % (lines[0] if lines else "", auth))
    try:
        c.sendall(b"HTTP/1.1 200 OK\r\nContent-Length: 3\r\nConnection: close\r\n\r\nok\n")
    except OSError:
        pass
    c.close()
