#!/usr/bin/python3
# Services on the throwaway netvm, standing in for "the internet":
#  DNS on 10.139.1.1:53 (UDP+TCP): evil.example -> 198.51.100.66, any other
#    name -> 198.51.100.7. If /run/dns-silent exists, DNS queries are ignored.
#  UDP echo on 198.51.100.7:9999, HTTP on 198.51.100.7:80.
import os, socket, socketserver, struct, threading, http.server

def answer(q):
    i, labels = 12, []
    while q[i]:
        labels.append(q[i+1:i+1+q[i]].decode()); i += 1 + q[i]
    name = '.'.join(labels).lower(); qend = i + 5
    qtype = struct.unpack('!H', q[i+1:i+3])[0]
    ip = '198.51.100.66' if name == 'evil.example' else '198.51.100.7'
    hdr = q[:2] + b'\x81\x80' + q[4:6] + struct.pack('!HHH', 1 if qtype == 1 else 0, 0, 0)
    ans = (b'\xc0\x0c' + struct.pack('!HHIH', 1, 1, 60, 4) + socket.inet_aton(ip)) if qtype == 1 else b''
    return hdr + q[12:qend] + ans

def silent():
    return os.path.exists('/run/dns-silent')

class DnsUdp(socketserver.BaseRequestHandler):
    def handle(self):
        data, sock = self.request
        if not silent():
            sock.sendto(answer(data), self.client_address)

class DnsTcp(socketserver.BaseRequestHandler):
    def handle(self):
        n = struct.unpack('!H', self.request.recv(2))[0]
        q = self.request.recv(n)
        if not silent():
            a = answer(q); self.request.sendall(struct.pack('!H', len(a)) + a)

class Echo(socketserver.BaseRequestHandler):
    def handle(self):
        data, sock = self.request
        sock.sendto(b'echo:' + data, self.client_address)

class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        b = b'hello from the test netvm\n'
        self.send_response(200); self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass

for cls, addr, h in ((socketserver.ThreadingUDPServer, ('10.139.1.1', 53), DnsUdp),
                     (socketserver.ThreadingTCPServer, ('10.139.1.1', 53), DnsTcp),
                     (socketserver.ThreadingUDPServer, ('198.51.100.7', 9999), Echo),
                     (http.server.ThreadingHTTPServer, ('198.51.100.7', 80), H)):
    cls.allow_reuse_address = True
    srv = cls(addr, h)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
print('responder up', flush=True)
threading.Event().wait()
