import collections
import glob
import json
import os
import struct
import subprocess
import tempfile

ACCEPTED = "/fuzz/accepted"
SEEDS = "/fuzz/seeds"
RPMCANON = "/fuzz/build-src/target/release/rpmcanon"


def canonical(path, tmp):
    out = os.path.join(tmp, os.path.basename(path) + ".canon")
    subprocess.run([RPMCANON, "--allow-old-pkgs", "--dbpath=/fuzz/keydb", "--", path, out], check=True,
                   capture_output=True)
    return open(out, "rb").read()


def regions(pkg):
    il, dl = struct.unpack(">II", pkg[104:112])
    index_start = 112
    store_start = index_start + il * 16
    tags = []
    for i in range(il):
        tag, ty, off, count = struct.unpack(">IIiI", pkg[index_start + i * 16:index_start + (i + 1) * 16])
        length = count if ty in (7, 6) else None
        tags.append((tag, store_start + off, length))
    main = (store_start + dl + 7) & ~7
    return tags, main


def where(pos, pkg):
    tags, main = regions(pkg)
    if pos < 96:
        return "lead"
    if pos >= main:
        return "main header or payload"
    for tag, start, length in tags:
        if length and start <= pos < start + length:
            return f"signature header tag {tag} byte {pos - start}"
    return "signature header (index/other)"


seed_by_nevra = {}
with tempfile.TemporaryDirectory() as tmp:
    for seed in sorted(glob.glob(os.path.join(SEEDS, "*.rpm"))):
        nevra = subprocess.run(["rpm", "-qp", "--nosignature", "--nodigest", "--qf", "%{NEVRA}", seed],
                               capture_output=True, text=True).stdout
        seed_by_nevra[nevra] = canonical(seed, tmp)
    summary = collections.Counter()
    details = []
    for out in sorted(glob.glob(os.path.join(ACCEPTED, "*.out.rpm"))):
        data = open(out, "rb").read()
        nevra = subprocess.run(["rpm", "-qp", "--nosignature", "--nodigest", "--qf", "%{NEVRA}", out],
                               capture_output=True, text=True).stdout
        ref = seed_by_nevra.get(nevra)
        if ref is None:
            summary["no matching seed"] += 1
            continue
        if data == ref:
            summary["identical to the seed's canonical output"] += 1
            continue
        diff = [i for i in range(min(len(data), len(ref))) if data[i] != ref[i]]
        places = sorted({where(i, ref) for i in diff})
        if len(data) != len(ref):
            places.append(f"length {len(ref)} -> {len(data)}")
        _, main_ref = regions(ref)
        _, main_out = regions(data)
        same_signed = ref[main_ref:] == data[main_out:]
        key = ("main header and payload identical" if same_signed else "MAIN HEADER OR PAYLOAD DIFFER") + \
              " | differs in: " + "; ".join(p.split(" byte")[0] for p in places)
        summary[key] += 1
        details.append({"sample": os.path.basename(out), "nevra": nevra, "differs": places[:12],
                        "main_header_and_payload_identical": same_signed})
json.dump({"summary": summary, "details": details}, open("/fuzz/variants-report.json", "w"), indent=1)
for k, v in summary.most_common():
    print(v, k)
