#!/usr/bin/env python3
import re, subprocess, sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read().split("\n")
exempt = {}
inside = None
for i, ln in enumerate(text, 1):
    if ln.startswith("<!-- models:"):
        inside = "pipeline"
    if inside == "pipeline":
        exempt[i] = "pipeline section"
        if ln.startswith("<!-- /models:"):
            inside = None
        continue
fence = False
for i, ln in enumerate(text, 1):
    if re.match(r"^(```|~~~)", ln):
        exempt.setdefault(i, "fenced block")
        fence = not fence
        continue
    if fence:
        exempt.setdefault(i, "fenced block")
out = subprocess.run([sys.argv[2], "--kind", "issue", "--repo", "faycalbaklouti/qubes-os-security-lab", path], capture_output=True, text=True).stdout
real, ex = [], {}
for ln in out.splitlines():
    if not ln.startswith("FAIL"):
        continue
    m = re.search(r"at line (\d+)", ln)
    if m and int(m.group(1)) in exempt:
        k = exempt[int(m.group(1))]
        ex[k] = ex.get(k, 0) + 1
    else:
        real.append(ln[:220])
print("exempt FAILs:", ex if ex else 0)
for r in real:
    print("OTHER", r)
