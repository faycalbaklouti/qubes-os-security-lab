#!/usr/bin/env python3
"""Move/rename advisory pages and rewrite links in tracked Markdown files.

Usage: python3 rename.py <repo-root> <mapping.json>
mapping.json: {"old/rel/path.md": "new/rel/path.md", ...}
"""
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from urllib.parse import unquote

root = Path(sys.argv[1]).resolve()
mapping = json.load(open(sys.argv[2]))
LINK = re.compile(r"(?<!!)(\[[^\]\n]+\]\()([^)\s]+)(\))")

for old, new in mapping.items():
    (root / new).parent.mkdir(parents=True, exist_ok=True)
    subprocess.check_call(["git", "-C", str(root), "mv", old, new])

inv = {v: k for k, v in mapping.items()}
files = subprocess.check_output(["git", "-C", str(root), "ls-files", "-z", "*.md"]).decode().split("\0")
changed = []
for rel in filter(None, files):
    path = root / rel
    old_rel = inv.get(rel, rel)
    old_dir = (root / old_rel).parent
    new_dir = path.parent
    text = path.read_text()
    orig = text

    def fix(m):
        target = m.group(2)
        if "://" in target or target.startswith(("mailto:", "/", "#")):
            return m.group(0)
        base, sep, anchor = target.partition("#")
        if not base:
            return m.group(0)
        resolved = os.path.normpath(old_dir / unquote(base))
        try:
            rrel = os.path.relpath(resolved, root)
        except ValueError:
            return m.group(0)
        new_target_rel = mapping.get(rrel, rrel)
        if rrel not in mapping and old_rel == rel:
            return m.group(0)
        if not (root / new_target_rel).exists() and rrel not in mapping:
            return m.group(0)
        nb = os.path.relpath(root / new_target_rel, new_dir)
        if base.endswith("/") and not nb.endswith("/"):
            nb += "/"
        return m.group(1) + nb + sep + anchor + m.group(3)

    # Rewrite links outside fenced code blocks only.
    out, fence = [], None
    for line in text.split("\n"):
        s = line.lstrip()[:3]
        if s in ("```", "~~~"):
            fence = None if fence == s else s if fence is None else fence
            out.append(line)
            continue
        out.append(LINK.sub(fix, line) if fence is None else line)
    text = "\n".join(out)
    # Full repo-relative path mentions (plain text, URLs, code).
    for old, new in mapping.items():
        text = text.replace(old, new)
        o2 = "/".join(old.split("/")[-2:])
        n2 = "/".join(new.split("/")[-2:])
        text = re.sub(r"(?<![\w/.-])" + re.escape(o2), n2, text)
    # Bare basenames not already prefixed.
    for old, new in mapping.items():
        ob, nb = os.path.basename(old), os.path.basename(new)
        text = re.sub(r"(?<![\w/-])" + re.escape(ob), nb, text)
    if text != orig:
        path.write_text(text)
        changed.append(rel)
print(json.dumps(changed, indent=1))
