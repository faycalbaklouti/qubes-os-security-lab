#!/usr/bin/python3
import struct
import subprocess
import sys

iface = sys.argv[1] if len(sys.argv) > 1 else "eth0"
num_vfs = int(sys.argv[2]) if len(sys.argv) > 2 else 2

raw = subprocess.check_output(["ethtool", "-d", iface, "raw", "on"])
regs = struct.unpack(f"<{len(raw) // 4}I", raw)


def pools(bits):
    names = []
    for n in range(8):
        if bits & (1 << n):
            names.append("pf" if n == num_vfs else f"vf{n}" if n < num_vfs else f"pool{n}")
    return "+".join(names) or "none"


print(f"RCTL={regs[32]:#010x} VT_CTL={regs[37]:#010x} DTXCTL={regs[41]:#010x} (RAR[0..15] from ethtool -d):")
for i in range(16):
    low, high = regs[179 + i], regs[195 + i]
    if not high & 0x80000000:
        continue
    mac = struct.pack("<IH", low, high & 0xFFFF)
    print(f"  RAR[{i:2d}] {':'.join('%02x' % b for b in mac)} -> {pools((high >> 18) & 0xFF)} (hi={high:#010x})")
