#!/usr/bin/python3
# Probes sent from the client qube. Each line: probe, and whether a reply came
# back (the netvm capture shows what actually left the firewall).
import socket, struct, sys, os, subprocess

def q(name, qtype=1):
    qid = os.urandom(2)
    body = b''.join(bytes([len(l)]) + l.encode() for l in name.split('.')) + b'\0' + struct.pack('!HH', qtype, 1)
    return qid + b'\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00' + body

def ans_ip(r):
    return socket.inet_ntoa(r[-4:]) if len(r) >= 16 and struct.unpack('!H', r[6:8])[0] else 'no-answer'

def dns_udp(server, name):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(3)
    try:
        s.sendto(q(name), (server, 53)); return 'reply ' + ans_ip(s.recv(512))
    except OSError as e:
        return 'no reply (%s)' % e.__class__.__name__

def dns_tcp(server, name):
    s = socket.socket(); s.settimeout(3)
    try:
        s.connect((server, 53)); m = q(name); s.sendall(struct.pack('!H', len(m)) + m)
        s.recv(2); return 'reply ' + ans_ip(s.recv(512))
    except OSError as e:
        return 'no reply (%s)' % e.__class__.__name__

def udp(ip, port, tag):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(2)
    try:
        s.sendto(tag.encode(), (ip, port)); return 'reply %r' % s.recv(100)
    except OSError as e:
        return 'no reply (%s)' % e.__class__.__name__

def tcp(ip, port):
    s = socket.socket(); s.settimeout(8)
    try:
        s.connect((ip, port)); return 'connected'
    except OSError as e:
        return 'no connection (%s)' % e.__class__.__name__

def http(ip):
    r = subprocess.run(['curl', '-sS', '-m', '10', 'http://%s/' % ip], capture_output=True, text=True)
    return (r.stdout or r.stderr).strip()

def ping(ip):
    r = subprocess.run(['ping', '-n', '-c', '1', '-W', '3', ip], capture_output=True, text=True)
    return 'reply' if r.returncode == 0 else 'no reply'

for spec in sys.argv[1:]:
    kind, *a = spec.split(':')
    f = {'dnsudp': dns_udp, 'dnstcp': dns_tcp, 'udp': lambda ip, p, t: udp(ip, int(p), t),
         'tcp': lambda ip, p: tcp(ip, int(p)), 'http': http, 'ping': ping}[kind]
    print('%-40s -> %s' % (spec, f(*a)), flush=True)
