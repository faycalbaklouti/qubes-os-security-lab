#!/usr/bin/env python3
# EXP-U25-ver: hot-plug / unplug a disk image on a lab's virtio-scsi bus over QMP.
#   hotplug.py <lab> add <id> <image> [ro]      (raw or qcow2 by extension)
#   hotplug.py <lab> del <id>
import json, socket, sys, time
lab, action, ident = sys.argv[1:4]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(30)
s.connect(f"/srv/e2e/{lab}/vm/qmp.sock"); f = s.makefile("rwb"); f.readline()
def call(obj, wait_event=None):
    f.write(json.dumps(obj).encode() + b"\n"); f.flush()
    res = None
    while True:
        r = json.loads(f.readline())
        if "event" in r:
            if wait_event and r["event"] == wait_event and res is not None:
                return res
            continue
        res = r
        if not wait_event or "error" in r:
            return r
print(call({"execute": "qmp_capabilities"}))
if action == "add":
    img = sys.argv[4]; ro = len(sys.argv) > 5 and sys.argv[5] == "ro"
    drv = "qcow2" if img.endswith(".qcow2") else "raw"
    print(call({"execute": "blockdev-add", "arguments": {"driver": drv, "node-name": ident, "read-only": ro,
                "file": {"driver": "file", "filename": img}}}))
    print(call({"execute": "device_add", "arguments": {"driver": "scsi-hd", "drive": ident, "bus": "scsi0.0",
                "id": ident + "-dev", "serial": ident}}))
else:
    print(call({"execute": "device_del", "arguments": {"id": ident + "-dev"}}, wait_event="DEVICE_DELETED"))
    time.sleep(1)
    print(call({"execute": "blockdev-del", "arguments": {"node-name": ident}}))
