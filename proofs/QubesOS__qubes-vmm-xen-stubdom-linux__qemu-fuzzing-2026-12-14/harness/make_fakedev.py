#!/usr/bin/env python3
"""audit: turn a sysfs capture of a real PCI device into a fake host device.

usage: make_fakedev.py <captured sysfs dir> <output dir>

The configuration space is reset to the state the stubdomain sees at qube
start: COMMAND 0x0102 (memory decode and SERR on, the value earlier-live-test read
through pcifront on bare-metal-host), MSI and MSI-X disabled, message address/data
cleared. config.wmask marks the bits a write can change on a real device:
COMMAND, cache line size, interrupt line, PM control, MSI control/address/
data/mask, MSI-X enable/function mask and the PCIe control registers.
Everything else, including BARs (emulated by pciback) and extended space, is
read-only.
"""
import os
import shutil
import sys

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
for f in os.listdir(src):
    if f != "config":
        shutil.copy(os.path.join(src, f), os.path.join(out, f))

cfg = bytearray(open(os.path.join(src, "config"), "rb").read())
wm = bytearray(len(cfg))


def setw(off, *mask):
    for i, m in enumerate(mask):
        wm[off + i] = m


def w16(off, v):
    cfg[off:off + 2] = v.to_bytes(2, "little")


def r16(off):
    return int.from_bytes(cfg[off:off + 2], "little")


w16(0x04, 0x0102)
setw(0x04, 0x47, 0x05)
setw(0x0c, 0xff)
setw(0x3c, 0xff)

caps = []
if r16(0x06) & 0x10:
    pos, seen = cfg[0x34] & 0xfc, set()
    while pos and pos not in seen and pos < 0x100:
        seen.add(pos)
        cid, nxt = cfg[pos], cfg[pos + 1] & 0xfc
        caps.append((cid, pos))
        if cid == 0x01:
            cfg[pos + 4] &= 0xfc
            setw(pos + 4, 0x03, 0x01)
        elif cid == 0x05:
            ctrl = r16(pos + 2) & ~0x0071
            w16(pos + 2, ctrl)
            setw(pos + 2, 0x71, 0x00)
            is64, pvm = ctrl & 0x80, ctrl & 0x100
            cfg[pos + 4:pos + 8] = bytes(4)
            setw(pos + 4, 0xfc, 0xff, 0xff, 0xff)
            data = pos + 8
            if is64:
                cfg[pos + 8:pos + 12] = bytes(4)
                setw(pos + 8, 0xff, 0xff, 0xff, 0xff)
                data = pos + 12
            cfg[data:data + 2] = bytes(2)
            setw(data, 0xff, 0xff)
            if pvm:
                setw(data + 4, 0xff, 0xff, 0xff, 0xff)
        elif cid == 0x11:
            w16(pos + 2, r16(pos + 2) & ~0xc000)
            setw(pos + 3, 0xc0)
        elif cid == 0x10:
            setw(pos + 8, 0xff, 0x7f)
            setw(pos + 0x10, 0xfb, 0x0f)
            setw(pos + 0x28, 0xff, 0xff)
            setw(pos + 0x30, 0xff, 0xff)
        pos = nxt

open(os.path.join(out, "config"), "wb").write(cfg)
open(os.path.join(out, "config.wmask"), "wb").write(wm)
print(out, "size", len(cfg), "caps", " ".join("%02x@%02x" % c for c in caps))
