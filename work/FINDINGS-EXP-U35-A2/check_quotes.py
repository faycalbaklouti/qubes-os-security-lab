#!/usr/bin/env python3
import os
import re
import sys

TRACKER = "/srv/lanes/FINDINGS-EXP-U35-A2/tracker"
pages = sys.argv[1:]
corpus = {}
for root, _dirs, files in os.walk(os.path.join(TRACKER, "proofs")):
    if "amdgpu-gem-blob-size" not in root and not any(
            root.startswith(os.path.join(TRACKER, "proofs", d)) for d in (
                "QubesOS__qubes-virtgpu-host__", "magma-gpu__rutabaga_gfx__", "virgl__virglrenderer__")):
        continue
    for name in files:
        if name.endswith(".md"):
            continue
        path = os.path.join(root, name)
        try:
            corpus[path] = open(path, encoding="utf-8").read().splitlines()
        except UnicodeDecodeError:
            pass
lines_everywhere = {}
for path, lines in corpus.items():
    for line in lines:
        lines_everywhere.setdefault(line, path)
bad = 0
for page in pages:
    text = open(os.path.join(TRACKER, page), encoding="utf-8").read()
    for block in re.findall(r"^```text\n(.*?)^```", text, re.S | re.M):
        for line in block.splitlines():
            if line in lines_everywhere:
                continue
            bad += 1
            print(f"NOT FOUND in {page}: {line[:120]!r}")
    print(f"checked {page}")
sys.exit(1 if bad else 0)
