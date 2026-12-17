import collections
import glob
import json
import os
import subprocess
import tempfile

SHIPPED = "/fuzz/shipped/usr/bin/rpmcanon"
BUILD = "/fuzz/build-src/target/release/rpmcanon"
SEEDS = "/fuzz/seeds"
ENV = {"LC_ALL": "C", "PATH": "/usr/bin:/bin"}


def run(binary, path, out):
    p = subprocess.run([binary, "--allow-old-pkgs", "--dbpath=/fuzz/keydb", "--", path, out],
                       capture_output=True, env=ENV, timeout=120)
    data = open(out, "rb").read() if p.returncode == 0 and os.path.exists(out) else None
    return p.returncode, data


def seed_suffixes():
    result = []
    for name in sorted(f for f in os.listdir(SEEDS) if f.endswith(".rpm")):
        pkg = open(os.path.join(SEEDS, name), "rb").read()
        il = int.from_bytes(pkg[104:108], "big")
        dl = int.from_bytes(pkg[108:112], "big")
        result.append(pkg[(96 + 16 + il * 16 + dl + 7) & ~7:])
    return result


suffixes = seed_suffixes()
inputs = []
for path in sorted(glob.glob("/fuzz/corpus/canon_full/*")):
    inputs.append(("canon_full", open(path, "rb").read()))
for path in sorted(glob.glob("/fuzz/corpus/canon_splice/*")):
    data = open(path, "rb").read()
    if data:
        inputs.append(("canon_splice", data[1:] + suffixes[data[0] % len(suffixes)]))
for path in sorted(glob.glob("/fuzz/accepted/*.in.rpm")):
    inputs.append(("accepted", open(path, "rb").read()))

counts = collections.Counter()
differences = []
with tempfile.TemporaryDirectory() as tmp:
    for kind, data in inputs:
        src = os.path.join(tmp, "in.rpm")
        open(src, "wb").write(data)
        a = run(SHIPPED, src, os.path.join(tmp, "a.rpm"))
        b = run(BUILD, src, os.path.join(tmp, "b.rpm"))
        same_verdict = (a[0] == 0) == (b[0] == 0)
        same_output = a[1] == b[1]
        counts[(kind, "accept" if a[0] == 0 else "reject", same_verdict and same_output)] += 1
        if not (same_verdict and same_output):
            differences.append({"kind": kind, "shipped_rc": a[0], "build_rc": b[0],
                                "outputs_equal": same_output})
        for f in ("a.rpm", "b.rpm"):
            try:
                os.unlink(os.path.join(tmp, f))
            except FileNotFoundError:
                pass
report = {"inputs": len(inputs),
          "counts": {f"{k} shipped={v} identical={s}": n for (k, v, s), n in sorted(counts.items())},
          "differences": differences[:50], "difference_count": len(differences)}
json.dump(report, open("/fuzz/logs/shipped-vs-build.json", "w"), indent=1)
print(json.dumps(report, indent=1)[:3000])
