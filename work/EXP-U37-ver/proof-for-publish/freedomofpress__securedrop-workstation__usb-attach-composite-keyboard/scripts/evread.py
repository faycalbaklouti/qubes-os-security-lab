#!/usr/bin/python3
# Runs as root in sd-devices: print the key events that arrive on the keyboard of the TEST test device.
import glob
import os
import select
import struct
import sys
import time

limit = float(sys.argv[1]) if len(sys.argv) > 1 else 60
fmt = "llHHi"
size = struct.calcsize(fmt)
names = {}
for path in glob.glob("/sys/class/input/event*/device/name"):
    names["/dev/input/" + path.split("/")[4]] = open(path).read().strip()
print("input devices:", names)
targets = [dev for dev, name in names.items() if "TEST" in name]
if not targets:
    print("NO_TEST_INPUT_DEVICE")
    sys.exit(1)
fds = {os.open(dev, os.O_RDONLY | os.O_NONBLOCK): dev for dev in targets}
print("READY", targets, flush=True)
end = time.time() + limit
seen = 0
while time.time() < end:
    ready, _, _ = select.select(list(fds), [], [], 1)
    for fd in ready:
        data = os.read(fd, size * 64)
        for off in range(0, len(data) - size + 1, size):
            _, _, etype, code, value = struct.unpack(fmt, data[off:off + size])
            if etype == 1:
                seen += 1
                print(f"EV_KEY on {fds[fd]}: code={code} value={value}", flush=True)
print(f"key events seen: {seen}")
