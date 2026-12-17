#!/usr/bin/python3
import base64, json, os, select, subprocess, time

PORT = "/dev/virtio-ports/dom0-ssh"


def writeall(fd, data):
    while data:
        data = data[os.write(fd, data):]


def handle(req):
    if "put" in req:
        with open(req["put"], "wb") as f:
            f.write(base64.b64decode(req["data"]))
        os.chmod(req["put"], req.get("mode", 0o644))
        return {"id": req["id"], "rc": 0, "out": ""}
    try:
        r = subprocess.run(req["cmd"], shell=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                           timeout=req.get("timeout", 600))
        return {"id": req["id"], "rc": r.returncode, "out": base64.b64encode(r.stdout).decode()}
    except subprocess.TimeoutExpired as e:
        return {"id": req["id"], "rc": -999, "out": base64.b64encode(e.stdout or b"").decode()}


def serve(fd):
    buf = b""
    poll = select.poll()
    poll.register(fd, select.POLLIN)
    while True:
        events = poll.poll(1000)
        if not events:
            continue
        if any(ev & select.POLLHUP for _, ev in events):
            buf = b""
            time.sleep(0.3)
            continue
        chunk = os.read(fd, 65536)
        if not chunk:
            time.sleep(0.3)
            continue
        buf += chunk
        while b"\n" in buf:
            line, buf = buf.split(b"\n", 1)
            writeall(fd, (json.dumps(handle(json.loads(line))) + "\n").encode())


while not os.path.exists(PORT):
    time.sleep(1)
serve(os.open(PORT, os.O_RDWR))
