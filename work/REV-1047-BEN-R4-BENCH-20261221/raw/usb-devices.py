#!/usr/bin/env python3
# PERF-855-BEN lab p855: hot-plug USB storage devices into the emulated xHCI (passed through to sys-usb), each its
# own USB device with one 64 MiB null-co disk (reads return zeroes, nothing stored on the host).
#   usb-devices.py add [N]   add hubs and N (default 50) usb-storage devices
#   usb-devices.py del       remove them
#   usb-devices.py list      show what QEMU has on the xHCI bus
# Layout: full-speed hubs on xHCI USB2 root ports 1-4; storage on hub ports x.1-x.7; nested hubs on 1.8, 2.8, 3.8, 4.8
# with storage on x.8.1-x.8.8, filled in order until N devices exist.
import json, socket, sys, time

VM = "/srv/e2e/r1047r4/vm"
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(30)
s.connect(VM + "/qmp.sock")
f = s.makefile("rwb")
f.readline()

def call(execute, **arguments):
    msg = {"execute": execute}
    if arguments:
        msg["arguments"] = arguments
    f.write(json.dumps(msg).encode() + b"\n")
    f.flush()
    while True:
        r = json.loads(f.readline())
        if "event" not in r:
            return r

call("qmp_capabilities")
action = sys.argv[1]
n = int(sys.argv[2]) if len(sys.argv) > 2 else 50

ports = []
for hub in "1234":
    ports += ["%s.%d" % (hub, p) for p in range(1, 8)]
for hub in "1234":
    ports += ["%s.8.%d" % (hub, p) for p in range(1, 9)]

if action == "add":
    for hub in "1234":
        print("hub", hub, call("device_add", driver="usb-hub", bus="xhci.0", port=hub, id="p855h" + hub))
        time.sleep(1)
    for hub in "1234":
        print("hub", hub + ".8", call("device_add", driver="usb-hub", bus="xhci.0", port=hub + ".8", id="p855h" + hub + "8"))
        time.sleep(1)
    for i, port in enumerate(ports[:n], 1):
        node = "p855n%02d" % i
        r1 = call("blockdev-add", driver="null-co", **{"node-name": node, "size": 64 * 1024 * 1024, "read-zeroes": True})
        r2 = call("device_add", driver="usb-storage", bus="xhci.0", port=port, drive=node, id="p855u%02d" % i,
                  serial="P855USB%02d" % i)
        print(i, port, "blockdev" if "return" in r1 else r1, "device" if "return" in r2 else r2, flush=True)
        time.sleep(0.5)
elif action == "del":
    for i in range(len(ports), 0, -1):
        r = call("device_del", id="p855u%02d" % i)
        if "return" in r:
            print("del", i)
    time.sleep(5)
    for i in range(1, len(ports) + 1):
        call("blockdev-del", **{"node-name": "p855n%02d" % i})
    for hub in ["18", "28", "38", "48", "1", "2", "3", "4"]:
        print("del hub", hub, call("device_del", id="p855h" + hub))
        time.sleep(1)
elif action == "list":
    r = call("human-monitor-command", **{"command-line": "info usb"})
    print(r.get("return", r))
