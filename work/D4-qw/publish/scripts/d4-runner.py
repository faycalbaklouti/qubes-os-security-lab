#!/usr/bin/python3
# Lane D4 test runner inside a throwaway Whonix KVM VM. Reads "<id> <base64 bash script>" lines
# from the virtio-serial port d4, runs each script as root and answers "<id> <rc> <base64 output>".
import base64
import os
import subprocess
import threading
import time

PORT = "/dev/virtio-ports/d4"
lock = threading.Lock()


def run(fd, cid, script):
    try:
        p = subprocess.run(["bash", "-s"], input=script.encode(), stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, timeout=3600)
        rc, out = p.returncode, p.stdout
    except subprocess.TimeoutExpired as e:
        rc, out = 124, (e.stdout or b"") + b"\n[runner: timeout]\n"
    msg = b"%s %d %s\n" % (cid, rc, base64.b64encode(out))
    with lock:
        view = memoryview(msg)
        while view:
            try:
                n = os.write(fd, view)
                view = view[n:]
            except OSError:
                time.sleep(0.5)


def main():
    while not os.path.exists(PORT):
        time.sleep(1)
    fd = os.open(PORT, os.O_RDWR)
    buf = b""
    while True:
        try:
            chunk = os.read(fd, 65536)
        except OSError:
            time.sleep(0.5)
            continue
        if not chunk:
            time.sleep(0.2)
            continue
        buf += chunk
        while b"\n" in buf:
            line, buf = buf.split(b"\n", 1)
            parts = line.strip().split(b" ", 1)
            if len(parts) != 2:
                continue
            script = base64.b64decode(parts[1]).decode()
            threading.Thread(target=run, args=(fd, parts[0], script), daemon=True).start()


main()
