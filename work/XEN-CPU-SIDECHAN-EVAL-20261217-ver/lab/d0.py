#!/usr/bin/python3
import base64, json, os, random, socket, sys

SOCK = "/srv/e2e/xcsver/vm/dom0-ssh.sock"


def call(req, timeout):
    s = socket.socket(socket.AF_UNIX)
    s.settimeout(timeout + 60)
    s.connect(SOCK)
    s.sendall((json.dumps(req) + "\n").encode())
    buf = b""
    while True:
        while b"\n" not in buf:
            chunk = s.recv(65536)
            if not chunk:
                raise SystemExit("agent closed the connection")
            buf += chunk
        line, buf = buf.split(b"\n", 1)
        res = json.loads(line)
        if res.get("id") == req["id"]:
            s.close()
            return res


rid = random.randrange(1 << 30)
if sys.argv[1] == "run":
    t = int(os.environ.get("D0_TIMEOUT", "600"))
    res = call({"id": rid, "cmd": sys.argv[2], "timeout": t}, t)
    sys.stdout.buffer.write(base64.b64decode(res["out"]))
    sys.exit(res["rc"] if 0 <= res["rc"] < 256 else 124)
elif sys.argv[1] == "put":
    data = open(sys.argv[2], "rb").read()
    mode = int(sys.argv[4], 8) if len(sys.argv) > 4 else 0o644
    res = call({"id": rid, "put": sys.argv[3], "data": base64.b64encode(data).decode(), "mode": mode}, 120)
    print("put", sys.argv[3], len(data), "rc", res["rc"])
