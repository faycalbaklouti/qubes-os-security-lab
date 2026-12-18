#!/usr/bin/env python3
import re
import sys

orig_patch, cut_patch, tracker = sys.argv[1], sys.argv[2], sys.argv[3]
orig = open(orig_patch).read().split("\n")
cut = open(cut_patch).read().split("\n")
if len(orig) != len(cut):
    sys.exit(f"line counts differ: {len(orig)} and {len(cut)}")
changes = {}
path, lineno = None, 0
for a, b in zip(orig, cut):
    if a.startswith("+++ b/"):
        path, lineno = a[6:], 0
        continue
    if a.startswith("@@"):
        lineno = int(re.match(r"@@ -\d+(?:,\d+)? \+(\d+)", a).group(1)) - 1
        continue
    if a.startswith("+") and path:
        lineno += 1
        if a != b:
            if not b.startswith("+"):
                sys.exit(f"cut removed the + of {path}:{lineno}")
            changes.setdefault(path, []).append((lineno, a[1:], b[1:]))
for path, edits in changes.items():
    full = f"{tracker}/{path}"
    lines = open(full).read().split("\n")
    for n, old, new in edits:
        if lines[n - 1] != old:
            sys.exit(f"{path}:{n} does not match the patch")
        lines[n - 1] = new
    text = re.sub(r"\n{3,}", "\n\n", "\n".join(lines))
    open(full, "w").write(text)
    print(f"{path}: {len(edits)} lines changed")
    for n, old, new in edits:
        print(f"  {n}: -{old[:150]}")
        print(f"  {n}: +{new[:150]}")
