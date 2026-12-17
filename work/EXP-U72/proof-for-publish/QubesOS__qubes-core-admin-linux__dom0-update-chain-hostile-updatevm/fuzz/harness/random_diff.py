import collections
import json
import os
import random
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

SEEDS = "/fuzz/seeds"
RPMCANON = "/fuzz/shipped/usr/bin/rpmcanon"
ENV = {"LC_ALL": "C", "PATH": "/usr/bin:/bin"}
N = int(sys.argv[1]) if len(sys.argv) > 1 else 20000
rng = random.Random(72)


def load():
    seeds = []
    for name in sorted(f for f in os.listdir(SEEDS) if f.endswith(".rpm")):
        pkg = open(os.path.join(SEEDS, name), "rb").read()
        il = int.from_bytes(pkg[104:108], "big")
        dl = int.from_bytes(pkg[108:112], "big")
        seeds.append((name, pkg, (96 + 16 + il * 16 + dl + 7) & ~7))
    return seeds


def mutate(pkg, limit):
    data = bytearray(pkg)
    for _ in range(rng.choice((1, 1, 2, 4, 8))):
        kind = rng.randrange(5)
        pos = rng.randrange(max(1, min(limit, len(data))))
        if pos >= len(data):
            continue
        if kind == 0:
            data[pos] ^= 1 << rng.randrange(8)
        elif kind == 1:
            data[pos] = rng.choice((0, 0xff, 0x7f, 0x80, rng.randrange(256)))
        elif kind == 2 and pos + 4 <= len(data):
            data[pos:pos + 4] = rng.choice((b"\0\0\0\0", b"\xff\xff\xff\xff", b"\x7f\xff\xff\xff",
                                            b"\x80\0\0\0", os.urandom(4)))
        elif kind == 3:
            del data[pos:pos + rng.randrange(1, 9)]
        else:
            data[pos:pos] = os.urandom(rng.randrange(1, 9))
    return bytes(data)


def check(item):
    index, name, data = item
    with tempfile.TemporaryDirectory(dir="/tmp") as tmp:
        src = os.path.join(tmp, "in.rpm")
        open(src, "wb").write(data)
        canon = subprocess.run([RPMCANON, "--allow-old-pkgs", "--dbpath=/fuzz/keydb", "--", src,
                                os.path.join(tmp, "out.rpm")], capture_output=True, env=ENV, timeout=60)
        keys = subprocess.run(["rpmkeys", "--dbpath", "/fuzz/keydb", "-K", "--define=_pkgverify_level all",
                               "--define=_pkgverify_flags 0x0", "--", src], capture_output=True, env=ENV, timeout=60)
        keys_ok = keys.returncode == 0 and keys.stdout.endswith(b": digests signatures OK\n")
        out_ok = None
        if canon.returncode == 0:
            outp = os.path.join(tmp, "out.rpm")
            k2 = subprocess.run(["rpmkeys", "--dbpath", "/fuzz/keydb", "-K", "--define=_pkgverify_level all",
                                 "--define=_pkgverify_flags 0x0", "--", outp], capture_output=True, env=ENV,
                                timeout=60)
            out_ok = k2.returncode == 0 and k2.stdout.endswith(b": digests signatures OK\n")
        result = (canon.returncode == 0, keys_ok, out_ok)
        if result[0] != result[1] or out_ok is False:
            keep = f"/fuzz/random-disagree/{index:05d}-{name}"
            os.makedirs("/fuzz/random-disagree", exist_ok=True)
            open(keep, "wb").write(data)
            return result, {"index": index, "seed": name, "rpmcanon_accepts": result[0], "rpmkeys_accepts_input": keys_ok,
                            "rpmkeys_accepts_output": out_ok, "rpmcanon_error": canon.stderr.decode(errors="replace")[:200],
                            "kept_as": keep}
        return result, None


seeds = load()
items = []
for i in range(N):
    name, pkg, main = seeds[i % len(seeds)]
    limit = main if i % 2 == 0 else len(pkg)
    items.append((i, name, mutate(pkg, limit)))
counts = collections.Counter()
cases = []
with ThreadPoolExecutor(max_workers=2) as pool:
    for result, case in pool.map(check, items):
        counts[result] += 1
        if case:
            cases.append(case)
report = {"inputs": N, "rpmcanon_binary": RPMCANON,
          "counts": {f"rpmcanon={'accept' if a else 'reject'} rpmkeys_input={'accept' if b else 'reject'} "
                     f"rpmkeys_output={c}": n for (a, b, c), n in sorted(counts.items(), key=str)},
          "disagreements": cases[:100], "disagreement_count": len(cases)}
json.dump(report, open("/fuzz/logs/random-diff.json", "w"), indent=1)
print(json.dumps({k: v for k, v in report.items() if k != "disagreements"}, indent=1))
for case in cases[:15]:
    print(case)
