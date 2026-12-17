#!/usr/bin/env python3
"""Run on the AWS lab host: start a point-in-time full backup of the live Qubes lab disk via QMP.

Usage: python3 qmp_backup.py start <target.qcow2> | status
"""
import json
import socket
import sys

SOCK = "/srv/qubes-lab/vm/qmp.sock"


def qmp(cmds):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(30)
    s.connect(SOCK)
    f = s.makefile("rw")
    json.loads(f.readline())  # greeting
    out = []
    for c in [{"execute": "qmp_capabilities"}] + cmds:
        f.write(json.dumps(c) + "\n")
        f.flush()
        while True:
            line = json.loads(f.readline())
            if "event" in line:
                continue
            out.append(line)
            break
    s.close()
    return out[1:]


if sys.argv[1] == "start":
    target = sys.argv[2]
    print(qmp([{"execute": "drive-backup", "arguments": {
        "device": "hd0", "job-id": "e2e-base", "sync": "full",
        "target": target, "format": "qcow2", "mode": "absolute-paths"}}]))
elif sys.argv[1] == "status":
    print(json.dumps(qmp([{"execute": "query-block-jobs"}]), indent=1))
