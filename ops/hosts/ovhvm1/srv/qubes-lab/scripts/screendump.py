#!/usr/bin/env python3
import socket, json, zlib, struct
from pathlib import Path
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(5)
s.connect('/srv/qubes-lab/vm/qmp.sock')
s.recv(4096)
s.sendall(json.dumps({'execute':'qmp_capabilities'}).encode() + b'\n')
s.recv(4096)
s.sendall(json.dumps({'execute':'screendump','arguments':{'filename':'/srv/qubes-lab/evidence/install-screen.ppm'}}).encode() + b'\n')
print('QMP:', s.recv(4096).decode().strip())
s.close()
p = Path('/srv/qubes-lab/evidence/install-screen.ppm')
data = p.read_bytes()
idx = 0; tokens = []
while len(tokens) < 4:
    while idx < len(data) and data[idx:idx+1] in b' \t\r\n': idx += 1
    if data[idx:idx+1] == b'#':
        while idx < len(data) and data[idx:idx+1] != b'\n': idx += 1
        continue
    st = idx
    while idx < len(data) and data[idx:idx+1] not in b' \t\r\n': idx += 1
    tokens.append(data[st:idx].decode())
idx += 1
w, h = int(tokens[1]), int(tokens[2])
rgb = data[idx:idx + w*h*3]
raw = b''.join(bytes([0]) + rgb[y*w*3:(y+1)*w*3] for y in range(h))
def ck(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
png = bytes([137,80,78,71,13,10,26,10]) + ck(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + ck(b'IDAT', zlib.compress(raw, 6)) + ck(b'IEND', b'')
Path('/srv/qubes-lab/evidence/install-screen.png').write_bytes(png)
print(f'PNG_OK {w}x{h} {len(png)}B')