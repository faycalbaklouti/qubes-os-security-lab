#!/usr/bin/env python3
import json, socket, sys, time

sock_path = sys.argv[1]
cmd = sys.argv[2]

def qmp_call(obj):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(10)
    s.connect(sock_path)
    s.recv(4096)
    s.sendall(json.dumps({"execute": "qmp_capabilities"}).encode() + b"\n")
    s.recv(4096)
    s.sendall(json.dumps(obj).encode() + b"\n")
    out = s.recv(65536).decode(errors="replace")
    s.close()
    return out

if cmd == "screendump":
    print(qmp_call({"execute": "screendump", "arguments": {"filename": sys.argv[3]}}))
elif cmd == "quit":
    print(qmp_call({"execute": "quit"}))
elif cmd == "powerdown":
    print(qmp_call({"execute": "system_powerdown"}))
elif cmd == "status":
    print(qmp_call({"execute": "query-status"}))
elif cmd == "keys":
    for k in sys.argv[3:]:
        qmp_call({"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": k}]}})
        time.sleep(0.15)
elif cmd == "text":
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(10)
    s.connect(sock_path)
    s.recv(4096)
    s.sendall(json.dumps({"execute": "qmp_capabilities"}).encode() + b"\n")
    s.recv(4096)
    for ch in sys.argv[3]:
        qcode = "ret" if ch == "\n" else ("spc" if ch == " " else ("minus" if ch == "-" else ("dot" if ch == "." else ("slash" if ch == "/" else ("equal" if ch == "=" else ch)))))
        s.sendall(json.dumps({"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": qcode}]}}).encode() + b"\n")
        time.sleep(0.06)
        s.recv(4096)
    s.close()
