#!/usr/bin/env python3
import re
import subprocess
import sys
from pathlib import Path

TRACKER = Path("/srv/lanes/DOCS-PROOFS-11-A2/tracker")
DRAFTS = Path("/srv/lanes/DOCS-PROOFS-11-A2/work/drafts")
FENCE = re.compile(r"^(```|~~~)([^\n]*)\n(.*?)^\1[ \t]*$", re.S | re.M)
MODELS = re.compile(r"<!-- models: [^>]+-->.*?<!-- /models: [^>]+-->", re.S)
TOKEN = re.compile(r"@@(F|I)(\d+)(?::([a-z]+))?@@|@@M(\d*)@@")


def base(rel):
    return subprocess.run(["git", "-C", str(TRACKER), "show", "HEAD:" + rel],
                          capture_output=True, text=True, check=True).stdout


def indented_blocks(text):
    spans = [(m.start(), m.end()) for m in FENCE.finditer(text)]
    lines = text.split("\n")
    blocks, cur, pos = [], [], 0
    prev_blank = True
    for line in lines:
        inside = any(a <= pos < b for a, b in spans)
        if not inside and line.startswith("    ") and (cur or prev_blank):
            cur.append(line[4:])
        else:
            if cur:
                blocks.append("\n".join(cur) + "\n")
                cur = []
            prev_blank = line.strip() == ""
        pos += len(line) + 1
    if cur:
        blocks.append("\n".join(cur) + "\n")
    return blocks


def fill(rel):
    old = base(rel)
    fences = list(FENCE.finditer(old))
    models = MODELS.findall(old)
    indented = indented_blocks(old)
    draft = (DRAFTS / (rel.split("/")[1] + ".md")).read_text()

    def sub(m):
        if m.group(1) == "F":
            f = fences[int(m.group(2))]
            if m.group(3):
                return f.group(1) + m.group(3) + "\n" + f.group(3) + f.group(1)
            return f.group(0)
        if m.group(1) == "I":
            return "```" + (m.group(3) or "text") + "\n" + indented[int(m.group(2))] + "```"
        if m.group(4):
            return models[int(m.group(4))]
        return "\n\n".join(models)

    out = TOKEN.sub(sub, draft)
    (TRACKER / rel).write_text(out)
    print(f"{rel}: {len(fences)} fences, {len(indented)} indented, {len(models)} models -> {len(out)} bytes")


if __name__ == "__main__":
    for rel in sys.argv[1:]:
        fill(rel)
