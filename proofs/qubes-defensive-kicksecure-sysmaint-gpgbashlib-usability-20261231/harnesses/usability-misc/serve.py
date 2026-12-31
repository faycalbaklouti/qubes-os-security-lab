#!/usr/bin/python3
"""
Serves hello.txt over HTTP and over HTTPS on 127.0.0.1, and redirects /redirect
on the HTTPS server to the HTTP server. Prints "HTTP-PORT HTTPS-PORT" when
both servers listen, and stops when its standard input closes.

Usage: serve.py CERT KEY
"""

import ssl
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

http_port = 0


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/hello.txt":
            body = b"hello\n"
            self.send_response(200)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/redirect":
            self.send_response(302)
            self.send_header("Location", f"http://127.0.0.1:{http_port}/hello.txt")
            self.send_header("Content-Length", "0")
            self.end_headers()
        else:
            self.send_error(404)

    def log_message(self, *args):
        pass


def main():
    global http_port
    cert, key = sys.argv[1:3]
    http_server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    http_port = http_server.server_address[1]
    https_server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.minimum_version = ssl.TLSVersion.TLSv1_3
    context.load_cert_chain(cert, key)
    https_server.socket = context.wrap_socket(https_server.socket, server_side=True)
    for server in (http_server, https_server):
        threading.Thread(target=server.serve_forever, daemon=True).start()
    print(http_port, https_server.server_address[1], flush=True)
    sys.stdin.read()


main()
