#!/usr/bin/python3
# T6-live item 2, runs as root inside the HVM qube that has the xHCI passed through.
# Moves BAR0 with one 4-byte config write while memory decode stays on, then
# checks config readback and where the BAR's MMIO actually answers.
import glob, mmap, os, subprocess, sys

def sh(cmd):
    return subprocess.run(cmd, shell=True, capture_output=True, text=True).stdout.strip()

dev = sh("lspci -D -n -d 8086:43ed | awk '{print $1}'")
if not dev:
    sys.exit("xHCI 8086:43ed not found in guest")
print("guest device:", dev, "| kernel", os.uname().release)

def cfg(reg):
    return int(sh(f"setpci -s {dev} {reg}"), 16)

def setcfg(reg, val):
    print(f"  $ setpci -s {dev} {reg}={val:#x}")
    subprocess.run(["setpci", "-s", dev, f"{reg}={val:#x}"], check=True)

def rd32(addr):
    fd = os.open("/dev/mem", os.O_RDONLY | os.O_SYNC)
    try:
        page = addr & ~0xfff
        m = mmap.mmap(fd, 0x1000, mmap.MAP_SHARED, mmap.PROT_READ, offset=page)
        v = int.from_bytes(m[addr - page: addr - page + 4], "little")
        m.close()
        return v
    finally:
        os.close(fd)

def iomem_ranges():
    out = []
    for line in open("/proc/iomem"):
        r = line.split(":")[0].strip()
        a, b = r.split("-")
        out.append((int(a, 16), int(b, 16), line.strip()))
    return out

drv = os.path.realpath(f"/sys/bus/pci/devices/{dev}/driver") if os.path.exists(f"/sys/bus/pci/devices/{dev}/driver") else None
print("driver before:", drv)
if drv:
    open(f"{drv}/unbind", "w").write(dev)
    print("unbound", dev, "from", os.path.basename(drv))

bar_lo = cfg("BASE_ADDRESS_0.L")
bar_hi = cfg("BASE_ADDRESS_1.L")
flags = bar_lo & 0xf
old = (bar_lo & ~0xf) | (bar_hi << 32)
size = 0x10000
cmd = cfg("COMMAND.W")
print(f"BAR0 lo={bar_lo:#010x} hi={bar_hi:#010x} -> address {old:#x}, flags {flags:#x}; COMMAND={cmd:#06x} (memory decode {'on' if cmd & 2 else 'off'})")

allr = iomem_ranges()
# only leaf entries are real users of the address space; "PCI Bus" windows contain free space
busy = [r for r in allr if not any(o is not r and r[0] <= o[0] and o[1] <= r[1] for o in allr)]
new = None
for k in list(range(1, 512)) + [-k for k in range(1, 512)]:
    cand = old + k * size
    if cand < 0xe0000000 or cand + size > 0xfec00000:
        continue
    if all(cand + size - 1 < a or cand > b for a, b, _ in busy):
        new = cand
        break
print(f"free target address for BAR0: {new:#x}")

def snap(label):
    lo = cfg("BASE_ADDRESS_0.L")
    c = cfg("COMMAND.W")
    print(f"[{label}] config: BAR0={lo:#010x} COMMAND={c:#06x} | MMIO read32 old {old:#x}+0 = {rd32(old):#010x} | new {new:#x}+0 = {rd32(new):#010x}")

print("\nconfig space (first 64 bytes) before:")
print(sh(f"lspci -s {dev} -xxx | sed -n '2,5p'"))
snap("0 baseline")
print("\nstep 1: one 4-byte write to BAR0, memory decode stays on")
setcfg("BASE_ADDRESS_0.L", (new & 0xffffffff) | flags)
snap("1 after 4-byte BAR0 write")
print("config space (first 64 bytes) after step 1:")
print(sh(f"lspci -s {dev} -xxx | sed -n '2,5p'"))
print("\nstep 2: toggle memory decode off and on (2-byte COMMAND writes)")
setcfg("COMMAND.W", cmd & ~2)
setcfg("COMMAND.W", cmd)
snap("2 after COMMAND toggle")
print("\nstep 3: move BAR0 back with one 4-byte write, decode on")
setcfg("BASE_ADDRESS_0.L", bar_lo)
snap("3 after 4-byte write back")
setcfg("COMMAND.W", cmd & ~2)
setcfg("COMMAND.W", cmd)
snap("4 after COMMAND toggle")

if drv:
    open(f"{drv}/bind", "w").write(dev)
    print("\nrebound", dev, "to", os.path.basename(drv))
print("regression: lsusb in guest:")
print(sh("sleep 2; lsusb"))
print(sh(f"dmesg | grep -i xhci | tail -4"))
