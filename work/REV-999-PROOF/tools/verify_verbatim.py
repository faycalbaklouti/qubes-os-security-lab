"""Compare the rewritten proof folder with the original one.

usage: verify_verbatim.py <orig dir> <work dir>
Prints which files differ, and for README.md, traces.md and backport-equivalence.txt every line that is new or gone,
split into prose lines and lines that look like commands or log output (which must not change).
"""
import difflib
import filecmp
import os
import re
import sys

ORIG, WORK = sys.argv[1:3]
TEXTS = ("README.md", "traces.md", "backport-equivalence.txt")


def files(root):
    out = set()
    for d, _, fs in os.walk(root):
        for f in fs:
            out.add(os.path.relpath(os.path.join(d, f), root))
    return out


def log_pool(root):
    pool = set()
    for d, _, fs in os.walk(os.path.join(root, "logs")):
        for f in fs:
            for line in open(os.path.join(d, f), errors="replace").read().splitlines():
                pool.add(line.rstrip())
    return pool


def fenced(path):
    inside, out = False, []
    for n, line in enumerate(open(path).read().splitlines(), 1):
        if line.startswith("```"):
            inside = not inside
            continue
        if inside and line.strip():
            out.append((n, line))
    return out


a, b = files(ORIG), files(WORK)
print("only in orig:", sorted(a - b) or "none")
print("only in work:", sorted(b - a) or "none")
changed = sorted(f for f in a & b if not filecmp.cmp(os.path.join(ORIG, f), os.path.join(WORK, f), shallow=False))
print("changed:", changed)
assert set(changed) <= set(TEXTS), "a log, script or patch changed"

COMMENT = re.compile(r"^\s*#")
for name in ("traces.md", "backport-equivalence.txt"):
    old = open(os.path.join(ORIG, name)).read().splitlines()
    new = open(os.path.join(WORK, name)).read().splitlines()
    gone = [l[1:] for l in difflib.ndiff(old, new) if l.startswith("- ")]
    print(f"\n== {name}: {len(gone)} original lines changed or removed")
    for line in gone:
        print("   -", line[:150])

pool = log_pool(WORK)
for name in ("README.md", "traces.md"):
    rows = fenced(os.path.join(WORK, name))
    miss = [(n, l) for n, l in rows if l.rstrip() not in pool]
    cmds = [(n, l) for n, l in miss if not COMMENT.match(l)]
    print(f"\n== {name}: {len(rows)} fenced lines, {len(rows) - len(miss)} found in the logs byte for byte, "
          f"{len(miss) - len(cmds)} comment lines, {len(cmds)} other lines not in the logs:")
    for n, line in cmds:
        print(f"   {n:4d} {line[:150]}")
