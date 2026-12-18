#!/usr/bin/env python3
import base64
import socket
import sys

SOCK_PATH = "/tmp/vchan_cmd.sock"


def main():
    if len(sys.argv) >= 3 and sys.argv[1] == "--b64":
        payload = base64.b64decode(sys.argv[2]).decode("utf-8")
    elif len(sys.argv) > 1 and sys.argv[1] != "-":
        payload = sys.argv[1]
    else:
        payload = sys.stdin.read()
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.settimeout(20.0)
        s.connect(SOCK_PATH)
        s.sendall((payload.strip() + "\n").encode("utf-8"))
        buf = b""
        while not buf.endswith(b"\n"):
            chunk = s.recv(65536)
            if not chunk:
                break
            buf += chunk
    sys.stdout.write(buf.decode("utf-8"))


if __name__ == "__main__":
    main()
