#!/usr/bin/env python3
"""EXP-U35: replay libFuzzer artifacts and group them by crash signature.

usage: bucket.py <binary> <artifact-dir> <out.json> [ENV=VAL ...]
A signature is the Rust panic location and message, or the sanitizer/libFuzzer
error kind with the first frames inside the server or rutabaga_gfx.
"""
import concurrent.futures
import json
import os
import re
import subprocess
import sys

binary, adir, outp = (os.path.abspath(a) for a in sys.argv[1:4])
env = dict(os.environ)
for kv in sys.argv[4:]:
    k, v = kv.split("=", 1)
    env[k] = v
env["ASAN_OPTIONS"] = "detect_leaks=0:abort_on_error=1"
MAX_PER_KIND = int(env.get("BUCKET_MAX", "400"))
FRAME = re.compile(r"#\d+ 0x[0-9a-f]+ in (.+?) (/\S+?):(\d+)")
OURS = ("qubes-virtgpu-host", "vgh-", "rutabaga_gfx", "magma-gpu", "vm-memory", "virtio-queue", "vhost-user-backend", "/vhost-0")


def frames(text, n=3):
    out = []
    for fn, path, line in FRAME.findall(text):
        if any(o in path for o in OURS):
            short = path.split("index.crates.io-1949cf8c6b5b557f/")[-1].split("/EXP-U35/")[-1]
            fn = re.sub(r"<|>|\{closure.*?\}|::h[0-9a-f]{16}", "", fn)[:70]
            out.append(f"{fn} {short}:{line}")
            if len(out) == n:
                break
    return out


def signature(text):
    m = re.search(r"panicked at (\S+?):(\d+):\d+:\n(.*)", text)
    if m:
        path = m.group(1).split("index.crates.io-1949cf8c6b5b557f/")[-1].split("/EXP-U35/")[-1]
        return f"panic {path}:{m.group(2)}: {m.group(3)[:110]}"
    m = re.search(r"ERROR: AddressSanitizer: out of memory: allocator is trying to allocate (0x[0-9a-f]+) bytes", text)
    if m:
        gib = int(m.group(1), 16) >> 30
        return f"asan-oom (allocation of {gib} GiB or more refused) | " + " <- ".join(frames(text, 1))
    m = re.search(r"ERROR: AddressSanitizer: (\S+)", text)
    if m:
        return f"asan {m.group(1)} | " + " <- ".join(frames(text))
    if "ERROR: libFuzzer: timeout" in text:
        return "timeout (the hung thread is not the one libFuzzer prints; classify by hand)"
    if "ERROR: libFuzzer: out-of-memory" in text:
        return "libfuzzer-oom | " + " <- ".join(frames(text))
    m = re.search(r"ERROR: libFuzzer: (.+)", text)
    if m:
        return f"libfuzzer {m.group(1)} | " + " <- ".join(frames(text))
    return None


def replay(name):
    path = os.path.join(adir, name)
    try:
        p = subprocess.run([binary, path, "-runs=1", "-timeout=5", "-rss_limit_mb=1024", "-detect_leaks=0"],
                           env=env, capture_output=True, timeout=40, cwd="/tmp")
        text = p.stderr.decode("utf-8", "replace")
    except subprocess.TimeoutExpired as e:
        text = (e.stderr or b"").decode("utf-8", "replace") + "\nERROR: libFuzzer: timeout (replay wall clock)"
    return name, os.path.getsize(path), signature(text) or "not-reproduced"


names = sorted(os.listdir(adir))
picked, per_kind = [], {}
for n in names:
    kind = n.split("-")[0]
    per_kind[kind] = per_kind.get(kind, 0) + 1
    if per_kind[kind] <= MAX_PER_KIND:
        picked.append(n)
buckets = {}
with concurrent.futures.ThreadPoolExecutor(max_workers=int(env.get("BUCKET_JOBS", "6"))) as ex:
    for name, size, sig in ex.map(replay, picked):
        b = buckets.setdefault(sig, {"count": 0, "smallest": None, "smallest_size": 1 << 30, "examples": []})
        b["count"] += 1
        if size < b["smallest_size"]:
            b["smallest"], b["smallest_size"] = name, size
        if len(b["examples"]) < 3:
            b["examples"].append(name)
res = {"binary": binary, "artifact_dir": adir, "artifacts_total": per_kind, "replayed": len(picked), "buckets": buckets}
json.dump(res, open(outp, "w"), indent=1, sort_keys=True)
print(f"artifacts {per_kind} replayed {len(picked)}")
for sig, b in sorted(buckets.items(), key=lambda kv: -kv[1]["count"]):
    print(f"{b['count']:5d}  {sig}\n         smallest={b['smallest']} ({b['smallest_size']} bytes)")
