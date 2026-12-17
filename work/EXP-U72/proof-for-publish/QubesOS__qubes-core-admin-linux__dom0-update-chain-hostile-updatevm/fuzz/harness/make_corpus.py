import base64
import os
import struct

SEEDS = "/fuzz/seeds"
CORPUS = "/fuzz/corpus"
DATA = "/fuzz/build-src/data"


def signature_header(pkg):
    il, dl = struct.unpack(">II", pkg[96 + 8:96 + 16])
    index = pkg[96 + 16:96 + 16 + il * 16]
    store = pkg[96 + 16 + il * 16:96 + 16 + il * 16 + dl]
    end = 96 + 16 + il * 16 + dl
    entries = [struct.unpack(">IIiI", index[i * 16:(i + 1) * 16]) for i in range(il)]
    return entries, store, (end + 7) & ~7


def dearmor(text):
    if not text.startswith(b"-----BEGIN"):
        return text
    lines = text.decode().splitlines()
    body = []
    inside = False
    for line in lines:
        if line.startswith("-----BEGIN"):
            inside = True
            continue
        if line.startswith("-----END"):
            break
        if inside and line and ":" not in line and not line.startswith("="):
            body.append(line)
    return base64.b64decode("".join(body)) if body else b""


for target in ("canon_full", "canon_splice", "sigpkt"):
    os.makedirs(os.path.join(CORPUS, target), exist_ok=True)

seeds = sorted(f for f in os.listdir(SEEDS) if f.endswith(".rpm"))
for k, name in enumerate(seeds):
    pkg = open(os.path.join(SEEDS, name), "rb").read()
    entries, store, offset = signature_header(pkg)
    open(os.path.join(CORPUS, "canon_full", name), "wb").write(pkg)
    open(os.path.join(CORPUS, "canon_splice", f"{k:02d}-{name}.prefix"), "wb").write(bytes([k]) + pkg[:offset])
    for tag, ty, off, count in entries:
        if tag in (267, 268, 1002, 1005) and ty == 7:
            open(os.path.join(CORPUS, "sigpkt", f"{name}.{tag}.sig"), "wb").write(store[off:off + count])
    print(f"seed {k}: {name} size={len(pkg)} main_header_offset={offset} sigtags={[e[0] for e in entries]}")

lua = os.path.join(DATA, "lua-5.4.2-1.fc33.x86_64.rpm")
if os.path.exists(lua):
    open(os.path.join(CORPUS, "canon_full", "lua-fc33-untrusted-key.rpm"), "wb").write(open(lua, "rb").read())
for asc in ("eddsa.asc", "trailing-junk.asc"):
    path = os.path.join(DATA, asc)
    if os.path.exists(path):
        raw = dearmor(open(path, "rb").read())
        if raw:
            open(os.path.join(CORPUS, "sigpkt", asc + ".bin"), "wb").write(raw)

with open("/fuzz/rpm.dict", "w") as d:
    for i, tok in enumerate([b"\xed\xab\xee\xdb", b"\x8e\xad\xe8\x01\x00\x00\x00\x00",
                             b"\x00\x00\x00\x3e", b"\x00\x00\x00\x3f", b"\x00\x00\x01\x0c",
                             b"\x00\x00\x01\x0b", b"\x00\x00\x01\x0d", b"\x00\x00\x01\x11",
                             b"\x00\x00\x03\xea", b"\x00\x00\x03\xec", b"\x00\x00\x03\xed",
                             b"\x00\x00\x03\xf0", b"\x00\x00\x00\x07", b"\x00\x00\x00\x06",
                             b"\x89\x02", b"\x88", b"\xc2", b"\x04\x00\x01\x08"]):
        d.write(f'k{i}="' + "".join(f"\\x{b:02x}" for b in tok) + '"\n')
print("corpus counts:", {t: len(os.listdir(os.path.join(CORPUS, t))) for t in ("canon_full", "canon_splice", "sigpkt")})
