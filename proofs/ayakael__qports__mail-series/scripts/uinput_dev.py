"""Create a virtual input device with /dev/uinput and keep it for N seconds.
usage: uinput_dev.py mouse|keyboard-mouse NAME SECONDS"""
import fcntl
import os
import struct
import sys
import time

UI_SET_EVBIT = 0x40045564
UI_SET_KEYBIT = 0x40045565
UI_SET_RELBIT = 0x40045566
UI_DEV_CREATE = 0x5501
UI_DEV_DESTROY = 0x5502
EV_SYN, EV_KEY, EV_REL = 0, 1, 2
REL_X, REL_Y = 0, 1
BTN_LEFT, BTN_RIGHT = 0x110, 0x111

kind, name, secs = sys.argv[1], sys.argv[2], int(sys.argv[3])
fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
for ev in (EV_SYN, EV_KEY, EV_REL):
    fcntl.ioctl(fd, UI_SET_EVBIT, ev)
for rel in (REL_X, REL_Y):
    fcntl.ioctl(fd, UI_SET_RELBIT, rel)
for key in (BTN_LEFT, BTN_RIGHT):
    fcntl.ioctl(fd, UI_SET_KEYBIT, key)
if kind == "keyboard-mouse":
    for key in range(1, 128):          # KEY_ESC .. normal keyboard keys
        fcntl.ioctl(fd, UI_SET_KEYBIT, key)
# struct uinput_user_dev: name[80], input_id{bustype,vendor,product,version}, ff_effects_max,
# absmax[64], absmin[64], absfuzz[64], absflat[64]
dev = struct.pack("80sHHHHi", name.encode(), 0x03, 0x1234, 0x5678, 1, 0) + b"\0" * (4 * 64 * 4)
os.write(fd, dev)
fcntl.ioctl(fd, UI_DEV_CREATE)
print(f"created {kind} device {name!r}", flush=True)
time.sleep(secs)
fcntl.ioctl(fd, UI_DEV_DESTROY)
os.close(fd)
