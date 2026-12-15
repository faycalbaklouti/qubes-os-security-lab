#!/usr/bin/python3
"""mkproof.py SPEC.json: write proof/<dir>/{traces.md,README.md,tested-paragraph.md} + copy raw logs.
SPEC: {"dir":..., "logs":[...], "readme":"...", "tested":"...", "build":"...", "extra_details":[[summary,text],...]}"""
import json, os, re, shutil, sys

L = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0"
spec = json.load(open(sys.argv[1]))
d = os.path.join(L, "proof", spec["dir"])
os.makedirs(os.path.join(d, "raw"), exist_ok=True)


def scrub(t):
    return t.replace("perf2bm", "test-host")


def split(path):
    text = scrub(open(path, encoding="utf-8", errors="replace").read())
    lines = text.splitlines()
    secs, cur, name = [], [], "Setup: versions and stock file hashes"
    for ln in lines:
        m = re.search(r"##### ARM (\w+): (\S+)", ln)
        if m:
            secs.append((name, cur)); cur = []
            name = "%s run: %s" % (m.group(1).capitalize(), os.path.basename(m.group(2)))
        elif "--- restore (trap)" in ln:
            secs.append((name, cur)); cur = []
            name = "Restore of the stock packages and final check"
        cur.append(ln)
    secs.append((name, cur))
    return [(n, c) for n, c in secs if any(x.strip() for x in c)]


for src, dst in spec.get("files", []):
    os.makedirs(os.path.dirname(os.path.join(d, dst)), exist_ok=True)
    shutil.copy(src, os.path.join(d, dst))
out = []
if spec.get("build"):
    out.append(("Build: how the tested packages were made", spec["build"]))
for lg in spec["logs"]:
    shutil.copy(lg, os.path.join(d, "raw", os.path.basename(lg)))
    for n, c in split(lg):
        out.append(("%s (%s)" % (n, os.path.basename(lg)) if len(spec["logs"]) > 1 else n, "\n".join(c)))
for n, t in spec.get("extra_details", []):
    if t.startswith("@file:"):
        t = open(t[6:], encoding="utf-8", errors="replace").read()
    out.append((n, scrub(t)))
os.makedirs(os.path.join(d, "traces"), exist_ok=True)
blocks = []
for i, (n, t) in enumerate(out, 1):
    slug = re.sub(r"[^a-z0-9]+", "-", n.lower()).strip("-")[:50]
    fn = "traces/%02d-%s.txt" % (i, slug)
    open(os.path.join(d, fn), "w").write(t.rstrip() + "\n")
    blocks.append({"summary": n, "file": fn})
json.dump(blocks, open(os.path.join(d, "traces", "blocks.json"), "w"), indent=1)
with open(os.path.join(d, "traces.md"), "w") as f:
    for n, t in out:
        f.write("<details><summary>%s</summary>\n\n```\n%s\n```\n\n</details>\n\n" % (n, t.rstrip()))
open(os.path.join(d, "README.md"), "w").write(spec["readme"].rstrip() + "\n")
open(os.path.join(d, "tested-paragraph.md"), "w").write(spec["tested"].rstrip() + "\n")
print(d, os.path.getsize(os.path.join(d, "traces.md")), "bytes of traces")
