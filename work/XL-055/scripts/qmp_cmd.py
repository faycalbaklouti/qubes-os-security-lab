#!/usr/bin/env python3
import json, socket, sys, time

sock_path = sys.argv[1]
cmd = json.loads(sys.argv[2])

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(10)
s.connect(sock_path)
f = s.makefile("rwb", buffering=0)
greeting = f.readline().decode()
f.write(b'{"execute":"qmp_capabilities"}\n')
cap = f.readline().decode()
f.write((json.dumps(cmd) + "\n").encode())
resp = f.readline().decode()
print(resp.strip())
s.close()
