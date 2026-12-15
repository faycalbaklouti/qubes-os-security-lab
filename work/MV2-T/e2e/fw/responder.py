#!/usr/bin/python3
# Services on the throwaway netvm (or OpenBSD-like gateway), standing in for "the internet":
#  DNS on 10.139.1.1:53 (UDP+TCP): evil.example -> 198.51.100.66, nx.example -> NXDOMAIN,
#    nodata.example -> NOERROR without an A record (both with an SOA in the authority section,
#    as real resolvers send), nxnosoa.example -> NXDOMAIN without an SOA, any other name -> 198.51.100.7.
#    If /run/dns-silent exists, DNS queries are ignored. Every query is logged.
#  UDP echo on 198.51.100.7:9999, HTTP on 198.51.100.7:80.
import os, socket, socketserver, struct, threading, http.server, time

def dname(s):
    return b''.join(bytes([len(l)]) + l.encode() for l in s.split('.') if l) + b'\0'

SOA = dname('example') + struct.pack('!HHIH', 6, 1, 60, 0)
SOA_RDATA = dname('ns.example') + dname('hostmaster.example') + struct.pack('!IIIII', 1, 3600, 600, 86400, 60)
SOA_RR = SOA[:-2] + struct.pack('!H', len(SOA_RDATA)) + SOA_RDATA

def answer(q):
    i, labels = 12, []
    while q[i]:
        labels.append(q[i+1:i+1+q[i]].decode()); i += 1 + q[i]
    name = '.'.join(labels).lower(); qend = i + 5
    qtype = struct.unpack('!H', q[i+1:i+3])[0]
    question = q[12:qend]
    if name == 'nxnosoa.example':
        return q[:2] + b'\x81\x83' + q[4:6] + struct.pack('!HHH', 0, 0, 0) + question, name, 'NXDOMAIN (no SOA)'
    if name == 'nx.example':
        return q[:2] + b'\x81\x83' + q[4:6] + struct.pack('!HHH', 0, 1, 0) + question + SOA_RR, name, 'NXDOMAIN (with SOA)'
    if name == 'nodata.example' or qtype != 1:
        return q[:2] + b'\x81\x80' + q[4:6] + struct.pack('!HHH', 0, 1, 0) + question + SOA_RR, name, 'NODATA (with SOA)'
    ip = '198.51.100.66' if name == 'evil.example' else '198.51.100.7'
    hdr = q[:2] + b'\x81\x80' + q[4:6] + struct.pack('!HHH', 1, 0, 0)
    ans = b'\xc0\x0c' + struct.pack('!HHIH', 1, 1, 60, 4) + socket.inet_aton(ip)
    return hdr + question + ans, name, ip

def silent():
    return os.path.exists('/run/dns-silent')

def log(proto, addr, name, what):
    print('%.3f dns-%s from %s:%d name=%s -> %s' % (time.time(), proto, addr[0], addr[1], name, what), flush=True)

class DnsUdp(socketserver.BaseRequestHandler):
    def handle(self):
        data, sock = self.request
        a, name, what = answer(data)
        if silent():
            log('udp', self.client_address, name, 'ignored (dns-silent)'); return
        log('udp', self.client_address, name, what)
        sock.sendto(a, self.client_address)

class DnsTcp(socketserver.BaseRequestHandler):
    def handle(self):
        n = struct.unpack('!H', self.request.recv(2))[0]
        q = self.request.recv(n)
        a, name, what = answer(q)
        if silent():
            log('tcp', self.client_address, name, 'ignored (dns-silent)'); return
        log('tcp', self.client_address, name, what)
        self.request.sendall(struct.pack('!H', len(a)) + a)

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
