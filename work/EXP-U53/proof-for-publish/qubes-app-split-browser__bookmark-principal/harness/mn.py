#!/usr/bin/env python3
import json
import socket
import sys
import time

for _ in range(180):
    try:
        sock = socket.create_connection(("127.0.0.1", 2828), timeout=30)
        break
    except OSError:
        time.sleep(1)
else:
    sys.exit("marionette not reachable")

sock.settimeout(200)
stream = sock.makefile("rb")


def read_msg():
    length_bytes = b""
    while True:
        ch = stream.read(1)
        if not ch:
            raise SystemExit("eof")
        if ch == b":":
            break
        length_bytes += ch
    return json.loads(stream.read(int(length_bytes)))


read_msg()
msg_id = 0


def call(name, params):
    global msg_id
    msg_id += 1
    payload = json.dumps([0, msg_id, name, params]).encode()
    sock.sendall(str(len(payload)).encode() + b":" + payload)
    resp = read_msg()
    if resp[2]:
        raise SystemExit(f"ERR {name} {resp[2]}")
    return resp[3]


call("WebDriver:NewSession", {"capabilities": {}})
try:
    call("Marionette:SetContext", {"value": "chrome"})
    script = open(sys.argv[1], encoding="utf-8").read()
    res = call("WebDriver:ExecuteScript", {"script": script, "args": []})
    print(json.dumps(res.get("value"), indent=2, ensure_ascii=False))
finally:
    call("WebDriver:DeleteSession", {})
