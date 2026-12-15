#!/usr/bin/env python3
# Assemble the public proof folder from the lane's raw logs: scrub qube names and machine IDs, write traces.md.
import os, re, shutil

L = "/srv/qubes-lab/runs/completion-20261212/L4-wg2"
OUT = f"{L}/proof/James333666999__qubes-core-wg__2"
RAW = f"{L}/raw"
SUBS = [("e2e-wg2-cli2", "client2"), ("e2e-wg2-cli", "client"), ("e2e-wg2-gw", "vpn-gw"), ("e2e-wg2-up", "upstream"),
        ("e2e-wg2-stock", "qcwg-stock"), ("e2e-wg2-pr2", "qcwg-pr2"), ("e2e-wg2", "e2e"),
        ("/root/e2e/L4-wg2", "/root/lane"), ("/root/e2e/LOCK", "<dom0 lock>"), ("/home/ubuntu/l4wg2", "~/build"),
        ("<lab-host>", "build-host"), ("perf3bm", "bm-host")]
BOOT = re.compile(r"(boot_id )[0-9a-f-]{36}")


def scrub(t):
    for a, b in SUBS:
        t = t.replace(a, b)
    return BOOT.sub(r"\1<scrubbed>", t)


os.makedirs(f"{OUT}/raw/confs", exist_ok=True)
os.makedirs(f"{OUT}/raw/superseded", exist_ok=True)
for root, _, files in os.walk(RAW):
    for f in files:
        src = os.path.join(root, f)
        rel = os.path.relpath(src, RAW)
        dst = os.path.join(OUT, "raw", rel.replace("confs/all/", "confs/"))
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        with open(src, errors="replace") as fh:
            t = fh.read()
        with open(dst, "w") as fh:
            fh.write(scrub(t))
for f in ("README.md", "tested-paragraph.md"):
    shutil.copy(f"{L}/{f}", f"{OUT}/{f}")


def sect(log, start, stop=None):
    t = open(f"{OUT}/raw/{log}").read()
    i = t.index(start)
    j = t.index(stop, i) if stop else len(t)
    return t[i:j].rstrip()


def fold(title, body):
    return f"<details><summary>{title}</summary>\n\n```text\n{body}\n```\n\n</details>\n"


hdr_end = "\n=== ["
parts = []
for v, name in (("stock", "stock bbcbd6f"), ("pr2", "PR #2 a4e4b88")):
    log = f"run-{v}.log"
    t = open(f"{OUT}/raw/{log}").read()
    head = t[: t.index(hdr_end)].rstrip()
    t1 = sect(log, f"=== [{v}] T1:", f"=== [{v}] K:")
    t2 = sect(log, f"=== [{v}] T2:", f"=== [{v}] T3:")
    t3 = sect(log, f"=== [{v}] T3:", f"=== [{v}] T1:")
    parts.append(fold(f"{name}: crafted DNS= line (T1)", head + "\n\n" + t1))
    parts.append(fold(f"{name}: DNS socket across qvpn use, DNS = Endpoint (T2, T3)", t2 + "\n\n" + t3))
    rest = sect(log, f"=== [{v}] T4:", f"=== [{v}] R:") + "\n\n" + sect(log, f"=== [{v}] R:", f"=== [{v}] T2:") + "\n\n" + \
        sect(log, f"=== [{v}] K:")
    parts.append(fold(f"{name}: boot, config tar check, normal use, kill switch, uplink capture, qmode=nat", rest))
b = open(f"{OUT}/raw/build.log").read()
u = open(f"{OUT}/raw/unit.log").read()
parts.append(fold("Build of both images and make test", b.rstrip() + "\n\n" + u.rstrip()))
open(f"{OUT}/traces.md", "w").write("\n".join(parts))
print(OUT, sum(len(p) for p in parts), "chars of traces")
for root, _, files in os.walk(OUT):
    for f in files:
        t = open(os.path.join(root, f), errors="replace").read()
        for bad in ("e2e-wg2", "perf3bm", "ef0697c8", "ip-172-31", "b09c74d7", "PRIV="):
            if bad in t:
                print("LEFT:", bad, "in", f)
