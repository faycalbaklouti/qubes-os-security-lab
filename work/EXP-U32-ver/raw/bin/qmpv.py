#!/usr/bin/env python3
import datetime
import json
import socket
import sys

LOG = "/srv/e2e/u32v/logs/qmp.log"
PATH = "/srv/e2e/u32v/vm/qmp.sock"

def now():
    return datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%fZ")

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(60)
s.connect(PATH)
f = s.makefile("rwb")
f.readline()
log = open(LOG, "a")

def call(obj, quiet=False):
    f.write(json.dumps(obj).encode() + b"\n")
    f.flush()
    while True:
        r = json.loads(f.readline())
        if "event" in r:
            line = f"{now()} EVENT {json.dumps(r)}"
            print(line)
            log.write(line + "\n")
            continue
        if not quiet:
            line = f"{now()} CMD {json.dumps(obj)}\n{now()} REPLY {json.dumps(r)}"
            print(line)
            log.write(line + "\n")
        return r

call({"execute": "qmp_capabilities"}, quiet=True)
for arg in sys.argv[1:]:
    call(json.loads(arg))
log.close()
