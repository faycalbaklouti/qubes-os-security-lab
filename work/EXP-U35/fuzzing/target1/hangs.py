#!/usr/bin/env python3
"""EXP-U35: classify timeout artifacts by where the server thread hangs.

usage: hangs.py <binary> <artifact-dir> <out.json> [ENV=VAL ...]
Each timeout-* input is replayed once. If the process is still alive after
HANG_WAIT seconds (default 4) gdb dumps all threads and the signature is the
first frames of the thread that runs the server's handle_event (named
vring-worker by the harness) inside the server, rutabaga_gfx or magma-gpu.
"""
import concurrent.futures
import json
import os
import re
import subprocess
import sys
import time

binary, adir, outp = (os.path.abspath(a) for a in sys.argv[1:4])
env = dict(os.environ)
for kv in sys.argv[4:]:
    k, v = kv.split("=", 1)
    env[k] = v
env["ASAN_OPTIONS"] = "detect_leaks=0"
WAIT = float(env.get("HANG_WAIT", "4"))
OURS = ("cross_domain/", "rutabaga", "vhost-device-gpu/src", "magma", "vhost-user-backend", "vm-memory", "virtio-queue")
FRAME = re.compile(r"^#\d+\s+(?:0x[0-9a-f]+ in )?(.+?) \(.*?\) (?:at|from) (\S+?)(?::(\d+))?$")


def sig_from_gdb(text):
    threads, cur = {}, None
    for line in text.splitlines():
        m = re.match(r'^Thread \d+ \(.*?"(.+?)"\)', line)
        if m:
            cur = m.group(1) + "#" + str(len(threads))
            threads[cur] = []
        elif cur and line.startswith("#"):
            threads[cur].append(line)
    out = []
    for name, lines in threads.items():
        if not name.startswith("vring-worker"):
            continue
        for line in lines:
            m = FRAME.match(line.strip())
            if not m:
                continue
            fn, path, ln = m.groups()
            if any(o in path for o in OURS):
                fn = re.sub(r"<.*", "", fn)
                short = path.split("index.crates.io-1949cf8c6b5b557f/")[-1].split("/EXP-U35/")[-1]
                out.append(f"{fn} {short}:{ln}")
                if len(out) == 3:
                    break
    return " <- ".join(out) if out else "hang, no server frame on the worker thread"


def replay(name):
    path = os.path.join(adir, name)
    p = subprocess.Popen([binary, path, "-runs=1", "-timeout=600", "-detect_leaks=0"], env=env,
                         stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, cwd="/tmp")
    t0 = time.time()
    while time.time() - t0 < WAIT and p.poll() is None:
        time.sleep(0.1)
    if p.poll() is not None:
        err = p.stderr.read().decode("utf-8", "replace")
        m = re.search(r"panicked at (\S+?):(\d+):\d+:\n(.*)", err)
        if m:
            return name, os.path.getsize(path), "panic " + m.group(1).split("/EXP-U35/")[-1] + ":" + m.group(2) + ": " + m.group(3)[:100]
        if "ERROR:" in err:
            return name, os.path.getsize(path), "error: " + re.search(r"ERROR: (.*)", err).group(1)[:120]
        return name, os.path.getsize(path), f"completes in {time.time() - t0:.1f}s when replayed alone (slow under fuzzing load, not a hang)"
    g = subprocess.run(["gdb", "-q", "-batch", "-p", str(p.pid), "-ex", "set pagination off", "-ex", "thread apply all bt 40"],
                       capture_output=True, timeout=120)
    p.kill()
    p.wait()
    return name, os.path.getsize(path), "hang: " + sig_from_gdb(g.stdout.decode("utf-8", "replace"))


names = sorted(n for n in os.listdir(adir) if n.startswith("timeout-"))
names = names[:int(env.get("HANG_MAX", "100000"))]
buckets = {}
with concurrent.futures.ThreadPoolExecutor(max_workers=int(env.get("HANG_JOBS", "3"))) as ex:
    for name, size, sig in ex.map(replay, names):
        b = buckets.setdefault(sig, {"count": 0, "smallest": None, "smallest_size": 1 << 30, "examples": []})
        b["count"] += 1
        if size < b["smallest_size"]:
            b["smallest"], b["smallest_size"] = name, size
        if len(b["examples"]) < 3:
            b["examples"].append(name)
json.dump({"binary": binary, "artifact_dir": adir, "timeouts": len(names), "buckets": buckets}, open(outp, "w"), indent=1, sort_keys=True)
print(f"timeouts replayed: {len(names)}")
for sig, b in sorted(buckets.items(), key=lambda kv: -kv[1]["count"]):
    print(f"{b['count']:5d}  {sig}\n         smallest={b['smallest']} ({b['smallest_size']} bytes)")
