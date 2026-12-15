#!/usr/bin/env python3
"""EXP-U35: seed corpus and dictionary for the fuzz_device target.

Each seed is a list of virtqueue requests in the harness framing
(u16 out_len, u16 in_len, bytes). The sequences are what the supported guest
proxy sends: create a cross-domain context, create and attach guest ring blobs,
INIT, query image requirements, create/map/unmap/unref a host blob, poll.
"""
import os
import struct
import sys

out = sys.argv[1]
os.makedirs(out, exist_ok=True)

GET_CAPSET_INFO, GET_CAPSET = 0x108, 0x109
RES_UNREF, ATTACH_BACKING, DETACH_BACKING, CREATE_BLOB = 0x102, 0x106, 0x107, 0x10C
CTX_CREATE, CTX_DESTROY, CTX_ATTACH, CTX_DETACH, SUBMIT_3D, MAP_BLOB, UNMAP_BLOB = (
    0x200, 0x201, 0x202, 0x203, 0x207, 0x208, 0x209)
FENCE, RING_IDX = 1, 2


def hdr(typ, ctx=0, flags=0, fence=0, ring=0):
    return struct.pack("<IIQIB3x", typ, flags, fence, ctx, ring)


def req(body, in_len=128):
    return struct.pack("<HH", len(body), in_len) + body


def ctx_create(ctx, capset, name=b"exp-u35"):
    return hdr(CTX_CREATE, ctx) + struct.pack("<II", len(name), capset) + name.ljust(64, b"\0")


def create_blob(ctx, res, blob_mem, blob_flags, blob_id, size, entries=()):
    b = hdr(CREATE_BLOB, ctx) + struct.pack("<IIIIQQ", res, blob_mem, blob_flags, len(entries), blob_id, size)
    for addr, length in entries:
        b += struct.pack("<QII", addr, length, 0)
    return b


def ctx_res(typ, ctx, res):
    return hdr(typ, ctx) + struct.pack("<II", res, 0)


def submit(ctx, stream, flags=0, fence=0, ring=0, fences=()):
    b = hdr(SUBMIT_3D, ctx, flags, fence, ring) + struct.pack("<II", len(stream), len(fences))
    for f in fences:
        b += struct.pack("<Q", f)
    return b + stream


def xd(cmd, body=b"", size=None, ring=0):
    size = 8 + len(body) if size is None else size
    return struct.pack("<BBHI", cmd, ring, size, 0) + body


def xd_init(query, channel, ctype):
    return xd(1, struct.pack("<III16s", query, channel, ctype, b""))


def xd_reqs(w, h, fmt=b"AR24", flags=0, size=None):
    return xd(2, struct.pack("<II4sI", w, h, fmt, flags), size)


def xd_send(ids=(), types=(), data=b""):
    idv = list(ids) + [0] * (28 - len(ids))
    tyv = list(types) + [0] * (28 - len(types))
    body = struct.pack("<II", len(ids), len(data)) + struct.pack("<28I", *idv) + struct.pack("<28I", *tyv) + struct.pack("<28I", *([0] * 28))
    return xd(4, body + data, size=8 + len(body) + len(data))


def xd_write(ident, data, hang_up=0):
    return xd(7, struct.pack("<IIII", ident, hang_up, len(data), 0) + data)


GUEST, HOST3D = 1, 2
MAPPABLE = 1
setup = [
    req(ctx_create(1, 5)),
    req(create_blob(0, 1, GUEST, MAPPABLE, 0, 4096, [(0x80000, 4096)])),
    req(create_blob(0, 2, GUEST, MAPPABLE, 0, 4096, [(0x81000, 4096)])),
    req(ctx_res(CTX_ATTACH, 1, 1)),
    req(ctx_res(CTX_ATTACH, 1, 2)),
]
seeds = {
    "capsets": [req(hdr(GET_CAPSET_INFO) + struct.pack("<II", 0, 0)), req(hdr(GET_CAPSET) + struct.pack("<II", 5, 0), 256),
                req(hdr(GET_CAPSET_INFO) + struct.pack("<II", 1, 0))],
    "init-query": setup + [
        req(submit(1, xd_init(1, 2, 0))),
        req(submit(1, xd_reqs(64, 64))),
        req(create_blob(1, 3, HOST3D, MAPPABLE, 2, 16384)),
        req(hdr(MAP_BLOB) + struct.pack("<IIQ", 3, 0, 0)),
        req(hdr(UNMAP_BLOB) + struct.pack("<II", 3, 0)),
        req(hdr(RES_UNREF) + struct.pack("<II", 3, 0)),
        req(hdr(CTX_DESTROY, 1)),
    ],
    "init-wayland": setup + [
        req(submit(1, xd_init(1, 2, 1))),
        req(submit(1, xd(3), FENCE | RING_IDX, 1, 1)),
        req(submit(1, xd_send(data=b"\x01\0\0\0\x01\0\x0c\0\x02\0\0\0"))),
        req(submit(1, xd(3), FENCE | RING_IDX, 2, 1)),
        req(create_blob(1, 3, HOST3D, MAPPABLE, 3, 8192)),
        req(hdr(MAP_BLOB) + struct.pack("<IIQ", 3, 0, 0x1000)),
        req(submit(1, xd_write(5, b"hello"))),
        req(submit(1, xd_send(ids=[0x80000001], types=[3], data=b"x"))),
        req(submit(1, xd(3), FENCE | RING_IDX, 3, 1)),
    ],
    "backing": [
        req(create_blob(0, 7, GUEST, MAPPABLE, 0, 8192, [(0x90000, 4096), (0x91000, 4096)])),
        req(hdr(DETACH_BACKING) + struct.pack("<II", 7, 0)),
        req(hdr(ATTACH_BACKING) + struct.pack("<II", 7, 1) + struct.pack("<QII", 0x92000, 4096, 0)),
        req(ctx_create(2, 5)),
        req(ctx_res(CTX_ATTACH, 2, 7)),
        req(ctx_res(CTX_DETACH, 2, 7)),
        req(hdr(RES_UNREF) + struct.pack("<II", 7, 0)),
    ],
    "fences": setup + [
        req(submit(1, xd_init(1, 2, 0))),
        req(submit(1, xd(3), FENCE | RING_IDX, 5, 0)),
        req(submit(1, xd(3), FENCE, 6, 0)),
        req(submit(1, xd(3), FENCE | RING_IDX, 7, 1)),
    ],
    "drm-ctx": [
        req(ctx_create(3, 6)), req(ctx_create(4, 0)), req(ctx_create(5, 2)),
        req(create_blob(3, 9, HOST3D, MAPPABLE, 1, 4096)),
        req(submit(3, struct.pack("<IIII", 1, 16, 0, 0))),
    ],
}
for name, reqs in seeds.items():
    with open(os.path.join(out, name), "wb") as f:
        f.write(b"".join(reqs))

with open(os.path.join(os.path.dirname(out.rstrip("/")), "virtgpu.dict"), "w") as f:
    for v in (0x100, 0x102, 0x106, 0x107, 0x108, 0x109, 0x10A, 0x10B, 0x10C, 0x10D, 0x200, 0x201, 0x202, 0x203, 0x204, 0x207, 0x208, 0x209, 0x300):
        f.write('"%s"\n' % "".join("\\x%02x" % b for b in struct.pack("<I", v)))
    for cmd in range(1, 14):
        for size in (8, 16, 20, 24, 32, 36):
            f.write('"%s"\n' % "".join("\\x%02x" % b for b in struct.pack("<BBH", cmd, 0, size)))
    for tok in (b"AR24", b"NV12", b"YV12", b"R8  "):
        f.write('"%s"\n' % "".join("\\x%02x" % b for b in tok))
print("seeds:", sorted(seeds), "->", out)
