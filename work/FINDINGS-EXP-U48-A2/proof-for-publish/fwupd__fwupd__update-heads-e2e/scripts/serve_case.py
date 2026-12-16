#!/usr/bin/python3
import http.server
import ssl
import sys

case_dir = sys.argv[1]
handler = lambda *a, **kw: http.server.SimpleHTTPRequestHandler(*a, directory=case_dir, **kw)
httpd = http.server.ThreadingHTTPServer(("127.0.0.1", 443), handler)
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.load_cert_chain("/srv/standin/srv.pem", "/srv/standin/srv.key")
httpd.socket = ctx.wrap_socket(httpd.socket, server_side=True)
print(f"serving {case_dir} on https://fwupd.org (127.0.0.1:443)", flush=True)
httpd.serve_forever()
