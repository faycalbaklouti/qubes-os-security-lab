#!/usr/bin/env python3
import json
import socket
import sys

SOCK = "/srv/e2e/u55v/vm/qmp.sock"


def main() -> int:
    cmd = json.loads(sys.argv[1])
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(15)
    s.connect(SOCK)
    f = s.makefile("rw")
    f.readline()
    f.write(json.dumps({"execute": "qmp_capabilities"}) + "\n")
    f.flush()
    f.readline()
    f.write(json.dumps(cmd) + "\n")
    f.flush()
    for line in f:
        reply = json.loads(line)
        if "return" in reply or "error" in reply:
            print("QMP", json.dumps(cmd), "->", json.dumps(reply))
            return 0 if "return" in reply else 1
    return 1


if __name__ == "__main__":
    sys.exit(main())
