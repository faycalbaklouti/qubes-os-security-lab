#!/usr/bin/env python3
import hashlib
import os
import struct
import sys

VDEV_LABEL_SIZE = 256 * 1024
VDEV_SKIP_SIZE = 16 * 1024
VDEV_PHYS_SIZE = 112 * 1024
ZEC_MAGIC = 0x0210DA7AB10C7A11


def label_offsets(size: int):
    aligned = (size // VDEV_LABEL_SIZE) * VDEV_LABEL_SIZE
    return [
        0,
        VDEV_LABEL_SIZE,
        aligned - 2 * VDEV_LABEL_SIZE,
        aligned - VDEV_LABEL_SIZE,
    ]


def xdr_str(s: bytes) -> bytes:
    pad = (-len(s)) % 4
    return struct.pack(">I", len(s)) + s + (b"\x00" * pad)


def recompute_phys_eck(buf: bytearray, phys_offset: int) -> None:
    eck_off = VDEV_PHYS_SIZE - 40
    magic_le = struct.unpack_from("<Q", buf, eck_off)[0]
    if magic_le != ZEC_MAGIC:
        raise ValueError(f"Unexpected zec_magic 0x{magic_le:x} at offset {phys_offset}")
    struct.pack_into("<Q", buf, eck_off, ZEC_MAGIC)
    struct.pack_into("<4Q", buf, eck_off + 8, phys_offset, 0, 0, 0)
    digest = hashlib.sha256(buf).digest()
    words = struct.unpack(">4Q", digest)
    struct.pack_into("<4Q", buf, eck_off + 8, *words)


def main():
    if len(sys.argv) not in (4, 6):
        print(
            f"Usage: {sys.argv[0]} <img_path> <old_guid> <new_guid> [<old_name> <new_name>]",
            file=sys.stderr,
        )
        sys.exit(2)
    path = sys.argv[1]
    old_guid = int(sys.argv[2], 0)
    new_guid = int(sys.argv[3], 0)
    old_name = sys.argv[4].encode() if len(sys.argv) == 6 else None
    new_name = sys.argv[5].encode() if len(sys.argv) == 6 else None
    if old_name is not None and len(old_name) != len(new_name):
        raise ValueError("old_name and new_name must have equal byte length")

    size = os.path.getsize(path)
    guid_old = xdr_str(b"pool_guid") + struct.pack(">IIQ", 8, 1, old_guid)
    guid_new = xdr_str(b"pool_guid") + struct.pack(">IIQ", 8, 1, new_guid)
    name_old = (
        xdr_str(b"name") + struct.pack(">II", 9, 1) + xdr_str(old_name)
        if old_name is not None
        else None
    )
    name_new = (
        xdr_str(b"name") + struct.pack(">II", 9, 1) + xdr_str(new_name)
        if new_name is not None
        else None
    )

    patched = 0
    with open(path, "r+b") as f:
        for loff in label_offsets(size):
            phys_off = loff + VDEV_SKIP_SIZE
            f.seek(phys_off)
            raw = bytearray(f.read(VDEV_PHYS_SIZE))
            idx = raw.find(guid_old)
            if idx == -1:
                raise ValueError(f"pool_guid {old_guid} not found in label at {loff}")
            raw[idx : idx + len(guid_old)] = guid_new
            if name_old is not None:
                nidx = raw.find(name_old)
                if nidx == -1:
                    raise ValueError(f"pool name {old_name!r} not found in label at {loff}")
                raw[nidx : nidx + len(name_old)] = name_new
            recompute_phys_eck(raw, phys_off)
            f.seek(phys_off)
            f.write(raw)
            patched += 1
    print(
        f"Patched {patched} labels in {path}: guid {old_guid}->{new_guid} name {old_name}->{new_name}"
    )


if __name__ == "__main__":
    main()
