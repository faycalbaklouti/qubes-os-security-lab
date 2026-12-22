#!/usr/bin/env python3
import json
import socket
import sys


def qmp_cmd(sock_path, hmp_cmd, cpu_index=None):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(10.0)
    s.connect(sock_path)
    f = s.makefile("rwb", buffering=0)
    f.readline()
    f.write(b'{"execute":"qmp_capabilities"}\n')
    f.readline()
    args = {"command-line": hmp_cmd}
    if cpu_index is not None:
        args["cpu-index"] = int(cpu_index)
    req = {"execute": "human-monitor-command", "arguments": args}
    f.write((json.dumps(req) + "\n").encode())
    while True:
        line = f.readline()
        if not line:
            raise RuntimeError("EOF from QMP")
        msg = json.loads(line.decode())
        if "return" in msg:
            s.close()
            return msg["return"]
        if "error" in msg:
            s.close()
            raise RuntimeError(f"QMP error: {msg['error']}")


if __name__ == "__main__":
    sock_path = sys.argv[1]
    hmp_cmd = sys.argv[2]
    cpu_idx = int(sys.argv[3]) if len(sys.argv) > 3 else None
    print(qmp_cmd(sock_path, hmp_cmd, cpu_idx).replace("\r", ""))
