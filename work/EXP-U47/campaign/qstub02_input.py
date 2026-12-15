#!/usr/bin/env python3
"""EXP-U47: hand-written generic-fuzz input for the QSTUB-02 path (test input,
written by hand, not found by the fuzzer; kept out of every fuzzing corpus).

usage: qstub02_input.py <xen|acpi> <output file>

Target lsi-unplug. Four DMA patterns feed the SCRIPTS fetches in order:
the memory-move instruction, its source address, its destination and the
moved bytes. DMODE.DIOM makes the destination an I/O port; writing DSP starts
SCRIPTS. Route "xen" moves 0x0001 to xen-platform port 0x10 (unplug IDE and
SCSI disks), route "acpi" moves 1 << 3 to the PIIX4 hotplug eject register
0xae08 (lsi53c895a sits in slot 3 behind xen-platform in slot 2).
"""
import struct
import sys

route, out = sys.argv[1], sys.argv[2]
OP_OUT, OP_ADD_DMA_PATTERN = 1, 7
LSI_IO = 2
SCRIPTS = 0x00200000
SOURCE = 0x00100000

if route == "xen":
    count, dest, data = 2, 0x10, struct.pack("<H", 0x0001)
else:
    count, dest, data = 4, 0xae08, struct.pack("<I", 1 << 3)


def pattern(payload):
    return bytes([OP_ADD_DMA_PATTERN, 0, 0]) + payload


def out_op(size, base, offset, value):
    return bytes([OP_OUT]) + struct.pack("<BBHI", size, base, offset, value)


ops = [
    pattern(struct.pack("<I", 0xC0000000 | count)),
    pattern(struct.pack("<I", SOURCE)),
    pattern(struct.pack("<I", dest)),
    pattern(data),
    out_op(0, LSI_IO, 0x38, 0x10),
    out_op(2, LSI_IO, 0x2c, SCRIPTS),
]
blob = b"FUZZ".join(ops)
assert all(b"FUZZ" not in op for op in ops)
open(out, "wb").write(blob)
print(out, len(blob), "bytes:", blob.hex())
