#!/usr/bin/env python3
"""Expand @@X|<file under evidence>|<start>|<end>[|x]@@ markers with verbatim lines of that file.
start: a regex, or "A>>B" = the first line matching B after the first line matching A.
end: a regex (the next line matching it, searched from the line after start) or "+N" (N more lines).
A trailing "|x" leaves the end line out. usage: expand.py EVIDENCE_DIR IN OUT"""
import re, sys
ev, src, dst = sys.argv[1:4]
out = []
for line in open(src).read().split("\n"):
    if not (line.startswith("@@X|") and line.endswith("@@")):
        out.append(line); continue
    parts = line[4:-2].split("|")
    excl = False
    if parts[-1] == "x":
        excl = True; parts = parts[:-1]
    f, a = parts[0], parts[1]
    b = "|".join(parts[2:])
    lines = open(ev + "/" + f, errors="replace").read().split("\n")
    base = 0
    if ">>" in a:
        pre, a = a.split(">>", 1)
        base = next((k for k, l in enumerate(lines) if re.search(pre, l)), None)
        if base is None:
            sys.exit("anchor not found: %s %s" % (f, pre))
    i = next((k for k in range(base, len(lines)) if re.search(a, lines[k])), None)
    if i is None:
        sys.exit("start not found: %s %s" % (f, a))
    if re.fullmatch(r"\+\d+", b):
        j = i + int(b[1:])
    else:
        j = next((k for k in range(i + 1, len(lines)) if re.search(b, lines[k])), None)
        if j is None:
            sys.exit("end not found: %s %s" % (f, b))
    if excl:
        j -= 1
    out.extend(l.rstrip() for l in lines[i:j + 1])
open(dst, "w").write("\n".join(out))
print("expanded", src, "->", dst)
