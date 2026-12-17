#!/usr/bin/python3
import http.server
import ssl
import sys

case_dir = sys.argv[1]


def handler(*args, **kwargs):
    return http.server.SimpleHTTPRequestHandler(*args, directory=case_dir, **kwargs)


httpd = http.server.ThreadingHTTPServer(("127.0.0.1", 443), handler)
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.load_cert_chain("/srv/standin/srv.pem", "/srv/standin/srv.key")
httpd.socket = ctx.wrap_socket(httpd.socket, server_side=True)
print(f"serving {case_dir} as https://fwupd.org and https://cdn.fwupd.org", flush=True)
httpd.serve_forever()
