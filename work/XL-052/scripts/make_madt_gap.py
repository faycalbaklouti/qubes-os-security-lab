#!/usr/bin/env python3
import struct
import sys


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else "/sys/firmware/acpi/tables/APIC"
    dst = sys.argv[2] if len(sys.argv) > 2 else "/boot/madt_gap.aml"
    ioapic_id = int(sys.argv[3], 0) if len(sys.argv) > 3 else 1
    ioapic_addr = int(sys.argv[4], 0) if len(sys.argv) > 4 else 0xFEC01000
    gsi_base = int(sys.argv[5], 0) if len(sys.argv) > 5 else 32

    data = bytearray(open(src, "rb").read())
    if data[:4] != b"APIC":
        raise SystemExit("not an APIC/MADT table")

    entry = struct.pack("<BBBBII", 1, 12, ioapic_id, 0, ioapic_addr, gsi_base)
    data.extend(entry)

    struct.pack_into("<I", data, 4, len(data))
    data[9] = 0
    data[9] = (-sum(data)) & 0xFF

    assert sum(data) % 256 == 0
    open(dst, "wb").write(data)
    print(f"wrote {dst}: len={len(data)} csum=0x{data[9]:02x} ioapic_id={ioapic_id} addr=0x{ioapic_addr:08x} gsi_base={gsi_base}")


if __name__ == "__main__":
    main()
