#!/usr/bin/env python3
import hashlib
import struct
import sys

DRIVER_ENTRY = 0x90
CONTEXT = 0x348
EXCEPTION = 0xF00
TRIAGE = 0x2000


def main(path):
    d = open(path, "rb").read()
    u32 = lambda o: struct.unpack_from("<I", d, o)[0]
    u64 = lambda o: struct.unpack_from("<Q", d, o)[0]
    if d[:8] != b"PAGEDU64" or u32(0xF98) != 4:
        sys.exit("not a 64-bit kernel triage dump")
    print("file bytes=%d sha256=%s" % (len(d), hashlib.sha256(d).hexdigest()))
    print("windows build=%d processors=%d" % (u32(12), u32(0x34)))
    code = u32(0x38)
    params = [u64(0x40 + 8 * i) for i in range(4)]
    print("bugcheck=0x%08x parameters=%s" % (code, " ".join("0x%016x" % p for p in params)))

    fields = ["ServicePackBuild", "SizeOfDump", "ValidOffset", "ContextOffset", "ExceptionOffset", "MmOffset",
              "UnloadedDriversOffset", "PrcbOffset", "ProcessOffset", "ThreadOffset", "CallStackOffset",
              "SizeOfCallStack", "DriverListOffset", "DriverCount", "StringPoolOffset", "StringPoolSize"]
    tri = {f: u32(TRIAGE + 4 * i) for i, f in enumerate(fields)}
    top = u64(TRIAGE + 0x48)
    stack_at, stack_len = tri["CallStackOffset"], tri["SizeOfCallStack"]

    drivers = []
    for i in range(tri["DriverCount"]):
        e = tri["DriverListOffset"] + DRIVER_ENTRY * i
        name_at = u32(e)
        name = d[name_at + 4:name_at + 4 + 2 * u32(name_at)].decode("utf-16le", "replace")
        drivers.append((u64(e + 0x38), u32(e + 0x48), name.rsplit("\\", 1)[-1]))

    def module(addr):
        for base, size, name in drivers:
            if base <= addr < base + size:
                return "%s+0x%x" % (name, addr - base)
        return None

    def stack64(addr):
        off = stack_at + (addr - top)
        if not stack_at <= off <= stack_at + stack_len - 8:
            return None
        return u64(off)

    print("loaded drivers=%d" % len(drivers))
    for base, size, name in sorted(drivers):
        if name.lower().startswith("xen"):
            print("  %-14s base=0x%016x size=0x%x" % (name, base, size))
    rip = u64(CONTEXT + 0xF8)
    print("context rip=0x%016x %s" % (rip, module(rip)))
    print("saved stack: 0x%016x to 0x%016x" % (top, top + stack_len))

    if code == 0x139:
        record, frame = params[2], params[1]
        addr = stack64(record + 16)
        if addr is not None:
            print("exception record: code=0x%08x address=0x%016x %s" % (stack64(record) & 0xFFFFFFFF, addr, module(addr)))
        trap_rip = stack64(frame + 0x168)
        if trap_rip is not None:
            print("trap frame: rip=0x%016x %s" % (trap_rip, module(trap_rip)))

    print("stack words that point into a loaded driver (lowest address first):")
    addr = top
    while addr + 8 <= top + stack_len:
        value = stack64(addr)
        where = module(value) if value is not None else None
        if where:
            print("  0x%016x  0x%016x  %s" % (addr, value, where))
        addr += 8


if __name__ == "__main__":
    main(sys.argv[1])
