#!/usr/bin/env python3
import re, subprocess, sys
repo, base, path = sys.argv[1:4]
old = subprocess.run(["git", "-C", repo, "show", "%s:%s" % (base, path)], capture_output=True, text=True, check=True).stdout
new = open("%s/%s" % (repo, path), encoding="utf-8").read()
pat = re.compile(r"<!-- models: (.+?) -->.*?<!-- /models: \1 -->\n", re.S)
ob = [m.group(0) for m in pat.finditer(old)]
nb = [m.group(0) for m in pat.finditer(new)]
bad = 0
if ob != nb:
    bad = 1
    print("MODELS sections differ: base %d, new %d" % (len(ob), len(nb)))
    for a, b in zip(ob, nb):
        if a != b:
            import difflib
            print("".join(difflib.unified_diff(a.splitlines(True), b.splitlines(True)))[:2000])
else:
    print("MODELS sections identical: %d" % len(ob))
if new.startswith("\n") or new.startswith(" "):
    bad = 1; print("SHAPE file starts with blank")
if not new.endswith("\n") or new.endswith("\n\n"):
    bad = 1; print("SHAPE file must end with exactly one newline")
if "\t" in re.sub(r"^(```|~~~).*?^\1", "", new, flags=re.S | re.M):
    print("NOTE tab outside fences")
sys.exit(bad)
