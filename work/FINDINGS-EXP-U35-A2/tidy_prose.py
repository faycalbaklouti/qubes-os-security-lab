#!/usr/bin/env python3
import re
import sys

for path in sys.argv[1:]:
    text = open(path).read()
    out, fence = [], False
    for line in text.split("\n"):
        if re.match(r"^\s*```", line):
            fence = not fence
            out.append(line)
            continue
        if not fence:
            line = re.sub(r"^ (?=\S)", "", line)
            line = re.sub(r"(?<=\S)  +(?=\S)", " ", line)
            line = re.sub(r"(?<=\S) {2,}\|$", " |", line)
            line = line.rstrip(" ")
        out.append(line)
    new = re.sub(r"\n{3,}", "\n\n", "\n".join(out))
    if new != text:
        open(path, "w").write(new)
        print("tidied", path)
