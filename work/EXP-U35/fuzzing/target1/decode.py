#!/usr/bin/env python3
"""EXP-U35: print a fuzz_device input as the list of virtio-gpu requests it encodes."""
import struct
import sys

NAMES = {0x100: "GET_DISPLAY_INFO", 0x101: "RESOURCE_CREATE_2D", 0x102: "RESOURCE_UNREF", 0x103: "SET_SCANOUT", 0x104: "RESOURCE_FLUSH",
         0x105: "TRANSFER_TO_HOST_2D", 0x106: "RESOURCE_ATTACH_BACKING", 0x107: "RESOURCE_DETACH_BACKING", 0x108: "GET_CAPSET_INFO",
         0x109: "GET_CAPSET", 0x10A: "GET_EDID", 0x10B: "RESOURCE_ASSIGN_UUID", 0x10C: "RESOURCE_CREATE_BLOB", 0x10D: "SET_SCANOUT_BLOB",
         0x200: "CTX_CREATE", 0x201: "CTX_DESTROY", 0x202: "CTX_ATTACH_RESOURCE", 0x203: "CTX_DETACH_RESOURCE", 0x204: "RESOURCE_CREATE_3D",
         0x205: "TRANSFER_TO_HOST_3D", 0x206: "TRANSFER_FROM_HOST_3D", 0x207: "SUBMIT_3D", 0x208: "RESOURCE_MAP_BLOB",
         0x209: "RESOURCE_UNMAP_BLOB", 0x300: "UPDATE_CURSOR", 0x301: "MOVE_CURSOR"}
XD = {1: "INIT", 2: "GET_IMAGE_REQUIREMENTS", 3: "POLL", 4: "SEND", 5: "RECEIVE", 6: "READ", 7: "WRITE", 8: "CREATE_SENTINEL",
      9: "SIGNAL_SENTINEL", 10: "DESTROY_SENTINEL", 11: "READ_CREATE_EVENT", 12: "IMPORT_VIRTIOFS_HANDLE", 13: "ASSIGN_SOCKET_UUID"}


def u32s(b):
    n = len(b) // 4
    return list(struct.unpack("<%dI" % n, b[:n * 4]))


data = open(sys.argv[1], "rb").read()
off = n = 0
while n < 30 and off + 4 <= len(data):
    out_len, in_len = struct.unpack_from("<HH", data, off)
    off += 4
    out_len = min(out_len, len(data) - off)
    body = data[off:off + out_len]
    off += out_len
    n += 1
    line = f"[{n}] out={out_len} in={in_len & 0x1fff}: "
    if len(body) < 24:
        print(line + "short request " + body.hex())
        continue
    typ, flags, fence, ctx, ring = struct.unpack_from("<IIQIB", body)
    line += f"{NAMES.get(typ, hex(typ))} ctx={ctx} flags={flags:#x} fence={fence} ring={ring}"
    rest = body[24:]
    if typ == 0x207 and len(rest) >= 8:
        size, nf = struct.unpack_from("<II", rest)
        stream = rest[8 + 8 * min(nf, (len(rest) - 8) // 8):]
        line += f" size={size} num_in_fences={nf} stream_bytes={len(stream)}"
        pos = 0
        while pos + 8 <= len(stream) and pos < 4096:
            cmd, r, csize = struct.unpack_from("<BBH", stream, pos)
            line += f"\n      xd {XD.get(cmd, cmd)} ring_idx={r} cmd_size={csize} args={[hex(x) for x in u32s(stream[pos + 8:pos + 8 + 32])]}"
            if csize == 0:
                line += "   <-- cmd_size 0"
                break
            pos += csize
    elif typ == 0x10C and len(rest) >= 32:
        res, mem, bf, ne, bid, size = struct.unpack_from("<IIIIQQ", rest)
        line += f" res={res} blob_mem={mem} blob_flags={bf:#x} nr_entries={ne} blob_id={bid} size={size} entries_present={(len(rest) - 32) // 16}"
    elif typ == 0x200 and len(rest) >= 8:
        nlen, init = struct.unpack_from("<II", rest)
        line += f" nlen={nlen} context_init={init:#x}"
    else:
        line += f" args={[hex(x) for x in u32s(rest[:32])]}"
    print(line)
