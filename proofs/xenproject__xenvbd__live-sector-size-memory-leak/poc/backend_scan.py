import re
import sys

img_path = sys.argv[1]
data = open(img_path, "rb").read()
print(f"IMAGE {img_path} size={len(data)}")

TRIG = re.compile(rb"U33V-TRIGGER-[^\n]{0,58}\n")
SECRET = re.compile(rb"U33V-VICTIM-SECRET-\d{12}")
tests = [("BASELINE", 100, 512), ("W1PAGE", 2048, 4096), ("W2SECT_E00", 1024, 512),
         ("W3SECT_000", 3072, 512), ("W4FOURPAGES", 4096, 16384)]


def report(name, off, length):
    chunk = data[off:off + length]
    trig = sum(len(m.group(0)) for m in TRIG.finditer(chunk))
    nonzero = sum(1 for b in chunk if b != 0)
    secret = len(SECRET.findall(chunk))
    print(f"REGION {name} off={off:#x} len={length} nonzero={nonzero} trigger_bytes={trig} "
          f"other_nonzero={nonzero - trig} victim_secret_hits={secret}")
    for page in range(0, length, 4096):
        p = chunk[page:page + 4096]
        nz = sum(1 for b in p if b != 0)
        if not nz:
            continue
        t = sum(len(m.group(0)) for m in TRIG.finditer(p))
        s = len(SECRET.findall(p))
        print(f"  page+{page:#07x} nonzero={nz} trigger_bytes={t} other_nonzero={nz - t} victim_secret_hits={s}")
        if nz - t > 0:
            stripped = TRIG.sub(lambda m: b"\0" * len(m.group(0)), p)
            first = next(i for i in range(len(stripped)) if stripped[i] != 0)
            seg = p[first:first + 96]
            print(f"    first_foreign_byte_at=+{page + first:#x} hex={seg[:48].hex()}")
            print(f"    ascii={seg.decode('latin-1').encode('unicode_escape').decode()[:180]}")


for name, lba, length in tests:
    report(f"{name}-unshifted(lba512={lba})", lba * 512, length)
    if name != "BASELINE":
        report(f"{name}-shifted-x8(lba512={lba})", lba * 8 * 512, length * 8)

hits = [m.start() for m in SECRET.finditer(data)]
print(f"TOTAL victim_secret_hits_in_image={len(hits)}")
for o in hits[:12]:
    print(f"  secret_at={o:#x} text={data[o:o + 63].decode('latin-1')!r}")
