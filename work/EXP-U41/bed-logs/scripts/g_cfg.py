#!/usr/bin/python3
import glob
import os
import struct
import sys

dev = None
for path in glob.glob("/sys/bus/pci/devices/*"):
    try:
        with open(path + "/vendor") as f_v, open(path + "/device") as f_d:
            if f_v.read().strip() == "0x8086" and f_d.read().strip() == "0x10ca":
                dev = path
    except OSError:
        pass
if dev is None:
    sys.exit("cfg: no 8086:10ca device in this qube")
guest_type = open("/sys/hypervisor/guest_type").read().strip() if os.path.exists("/sys/hypervisor/guest_type") else "?"
print(f"cfg: device {os.path.basename(dev)} virt={guest_type}")

drv = dev + "/driver"
if os.path.islink(drv):
    with open(drv + "/unbind", "w") as f:
        f.write(os.path.basename(dev))
    print("cfg: igbvf unbound")

cfg = dev + "/config"
SIZES = {1: "<B", 2: "<H", 4: "<I"}


def rd(off, size):
    with open(cfg, "rb") as f:
        f.seek(off)
        data = f.read(size)
    if len(data) != size:
        return None
    return struct.unpack(SIZES[size], data)[0]


def wr(off, size, val):
    try:
        with open(cfg, "r+b", buffering=0) as f:
            f.seek(off)
            f.write(struct.pack(SIZES[size], val))
        return "ok"
    except OSError as err:
        return f"errno {err.errno}"


def fmt(val, size):
    return "short-read" if val is None else f"{val:#0{2 + 2 * size}x}"


def attempt(name, off, size, val, restore=True):
    before = rd(off, size)
    res = wr(off, size, val)
    after = rd(off, size)
    took = "CHANGED" if after != before else "unchanged"
    print(f"cfg: {name}: off={off:#05x} size={size} before={fmt(before, size)} wrote={fmt(val, size)} write={res} after={fmt(after, size)} -> {took}")
    if restore and before is not None and after != before:
        wr(off, size, before)
    return before, after


caps = {}
ptr = rd(0x34, 1)
while ptr and ptr != 0xFF and len(caps) < 16:
    caps[rd(ptr, 1)] = ptr
    ptr = rd(ptr + 1, 1)
print("cfg: capabilities: " + " ".join(f"{cid:#04x}@{off:#04x}" for cid, off in sorted(caps.items())))

cmd = rd(0x04, 2)
attempt("COMMAND set INTx-disable", 0x04, 2, cmd | 0x0400)
attempt("COMMAND clear bus-master", 0x04, 2, cmd & ~0x0004)
bar0 = rd(0x10, 4)
attempt("BAR0 move by 1 MiB", 0x10, 4, (bar0 ^ 0x00100000) if bar0 is not None else 0)
attempt("INTERRUPT_LINE", 0x3C, 1, 0x5A)
if 0x11 in caps:
    ctl = rd(caps[0x11] + 2, 2)
    attempt("MSI-X control set MASKALL", caps[0x11] + 2, 2, ctl | 0x4000)
    attempt("MSI-X control set ENABLE", caps[0x11] + 2, 2, ctl | 0x8000)
if 0x10 in caps:
    pcie = caps[0x10]
    devcap = rd(pcie + 4, 4)
    print(f"cfg: PCIe cap at {pcie:#04x}: DEVCAP={fmt(devcap, 4)} FLR-capable={bool(devcap and devcap & (1 << 28))}")
    devctl = rd(pcie + 8, 2)
    attempt("DEVCTL toggle bit0 (CERE)", pcie + 8, 2, devctl ^ 0x0001)
    attempt("DEVCTL set bit15 (initiate FLR)", pcie + 8, 2, devctl | 0x8000, restore=False)
    print(f"cfg: after FLR attempt: COMMAND={fmt(rd(0x04, 2), 2)} (was {fmt(cmd, 2)})")
ext = rd(0x100, 4)
print(f"cfg: extended config header at 0x100 = {fmt(ext, 4)}")
attempt("extended config 0x104", 0x104, 4, 0xA5A5A5A5)
attempt("unclaimed byte 0xE0", 0xE0, 1, 0x5A)
print("cfg: done")
