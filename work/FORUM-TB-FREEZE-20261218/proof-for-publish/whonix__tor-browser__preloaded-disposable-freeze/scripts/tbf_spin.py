#!/usr/bin/python3
"""Make Tor Browser's parent main thread spin, as a stand-in for the reported
freeze: Marionette (browser started with --marionette) runs `while(true){}`
in chrome context. Used only to validate tbf_detect.py and
tb-freeze-capture.sh against a known spinning main thread."""
import json
import socket
import time


def read_packet(sock):
    head = b""
    while not head.endswith(b":"):
        head += sock.recv(1)
    size = int(head[:-1])
    body = b""
    while len(body) < size:
        body += sock.recv(size - len(body))
    return json.loads(body)


def send(sock, msg_id, name, params):
    data = json.dumps([0, msg_id, name, params]).encode()
    sock.sendall(str(len(data)).encode() + b":" + data)


for _ in range(60):
    try:
        s = socket.create_connection(("127.0.0.1", 2828), timeout=5)
        break
    except OSError:
        time.sleep(1)
print("hello:", read_packet(s).get("applicationType"))
send(s, 1, "WebDriver:NewSession", {"capabilities": {}})
print("session:", str(read_packet(s))[:120])
send(s, 2, "Marionette:SetContext", {"value": "chrome"})
print("context:", read_packet(s))
send(s, 3, "WebDriver:SetTimeouts", {"script": None})
print("timeouts:", read_packet(s))
send(s, 4, "WebDriver:ExecuteScript", {"script": "while (true) {}", "args": []})
s.settimeout(3)
try:
    print("unexpected reply:", str(read_packet(s))[:300])
except (socket.timeout, TimeoutError):
    print("no reply after 3 s: main thread is running the loop")
