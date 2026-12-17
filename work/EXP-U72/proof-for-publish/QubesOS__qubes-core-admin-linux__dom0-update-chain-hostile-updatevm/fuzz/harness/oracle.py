import collections
import glob
import hashlib
import json
import os
import subprocess
import sys
import tempfile

KEYDB = "/fuzz/keydb"
RPMCANON = "/fuzz/build-src/target/release/rpmcanon"
ACCEPTED = "/fuzz/accepted"
CORPUS = "/fuzz/corpus"
SEEDS = "/fuzz/seeds"
ENV = {"LC_ALL": "C", "PATH": "/usr/bin:/bin"}


def rpmkeys_ok(path):
    p = subprocess.run(["rpmkeys", "--dbpath", KEYDB, "-K", "--define=_pkgverify_level all",
                        "--define=_pkgverify_flags 0x0", "--", path],
                       capture_output=True, env=ENV, timeout=120)
    return p.returncode == 0 and p.stdout == path.encode() + b": digests signatures OK\n"


def rpmcanon(path, out):
    p = subprocess.run([RPMCANON, "--allow-old-pkgs", "--dbpath=" + KEYDB, "--", path, out],
                       capture_output=True, env=ENV, timeout=120)
    return p.returncode == 0, p.stderr.decode(errors="replace").strip()


def query(path, fmt):
    p = subprocess.run(["rpm", "--dbpath", KEYDB, "-qp", "--nosignature", "--nodigest", "--qf", fmt, path],
                       capture_output=True, env=ENV, timeout=120)
    return p.stdout.decode(errors="replace") if p.returncode == 0 else None


def check_accepted():
    results = []
    for out in sorted(glob.glob(os.path.join(ACCEPTED, "*.out.rpm"))):
        base = out[:-len(".out.rpm")]
        inp = base + ".in.rpm"
        meta = dict(line.split("=", 1) for line in open(base + ".meta").read().splitlines() if "=" in line)
        with tempfile.TemporaryDirectory() as tmp:
            again = os.path.join(tmp, "again.rpm")
            binary_ok, binary_err = rpmcanon(inp, again)
            same_bytes = binary_ok and open(again, "rb").read() == open(out, "rb").read()
        sha256header = query(out, "%{SHA256HEADER}")
        row = {
            "sample": os.path.basename(base),
            "output_passes_rpmkeys": rpmkeys_ok(out),
            "input_passes_rpmkeys": rpmkeys_ok(inp),
            "binary_accepts_input": binary_ok,
            "binary_output_identical": same_bytes,
            "librpm_sha256header_equals_verified": sha256header == meta.get("verified_main_header_sha256"),
            "nevra_output": query(out, "%{NEVRA}"),
            "nevra_input": query(inp, "%{NEVRA}"),
            "meta": meta,
        }
        row["oracle_ok"] = all([row["output_passes_rpmkeys"], row["binary_accepts_input"],
                                row["binary_output_identical"], row["librpm_sha256header_equals_verified"]])
        if not binary_ok:
            row["binary_error"] = binary_err
        results.append(row)
    return results


def seed_suffixes():
    seeds = []
    for name in sorted(f for f in os.listdir(SEEDS) if f.endswith(".rpm")):
        pkg = open(os.path.join(SEEDS, name), "rb").read()
        il = int.from_bytes(pkg[104:108], "big")
        dl = int.from_bytes(pkg[108:112], "big")
        seeds.append(pkg[(96 + 16 + il * 16 + dl + 7) & ~7:])
    return seeds


def corpus_differential(limit):
    seeds = seed_suffixes()
    matrix = collections.Counter()
    disagreements = []
    samples = []
    for path in sorted(glob.glob(os.path.join(CORPUS, "canon_full", "*")))[:limit]:
        samples.append(("canon_full", path, open(path, "rb").read()))
    for path in sorted(glob.glob(os.path.join(CORPUS, "canon_splice", "*")))[:limit]:
        data = open(path, "rb").read()
        if data:
            samples.append(("canon_splice", path, data[1:] + seeds[data[0] % len(seeds)]))
    with tempfile.TemporaryDirectory() as tmp:
        for target, path, pkg in samples:
            inp = os.path.join(tmp, "in.rpm")
            open(inp, "wb").write(pkg)
            canon_ok, canon_err = rpmcanon(inp, os.path.join(tmp, "out.rpm"))
            keys_ok = rpmkeys_ok(inp)
            matrix[(target, canon_ok, keys_ok)] += 1
            if canon_ok != keys_ok:
                digest = hashlib.sha256(pkg).hexdigest()
                keep = os.path.join("/fuzz/disagree", digest + ".rpm")
                os.makedirs("/fuzz/disagree", exist_ok=True)
                open(keep, "wb").write(pkg)
                disagreements.append({"target": target, "corpus_file": os.path.basename(path),
                                      "rpmcanon_accepts": canon_ok, "rpmkeys_accepts": keys_ok,
                                      "rpmcanon_error": canon_err, "kept_as": keep})
    return {"matrix": {f"{t} rpmcanon={'ok' if c else 'reject'} rpmkeys={'ok' if k else 'reject'}": n
                       for (t, c, k), n in sorted(matrix.items())},
            "disagreements": disagreements}


if __name__ == "__main__":
    limit = int(sys.argv[1]) if len(sys.argv) > 1 else 5000
    accepted = check_accepted()
    differential = corpus_differential(limit)
    report = {"accepted_samples": len(accepted),
              "accepted_oracle_failures": [r for r in accepted if not r["oracle_ok"]],
              "accepted": accepted,
              "corpus_differential": differential}
    json.dump(report, open("/fuzz/oracle-report.json", "w"), indent=1)
    print(json.dumps({"accepted_samples": len(accepted),
                      "accepted_oracle_failures": len(report["accepted_oracle_failures"]),
                      "matrix": differential["matrix"],
                      "disagreements": len(differential["disagreements"])}, indent=1))
