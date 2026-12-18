#!/usr/bin/env python3
import re
import sys

work, tracker, files = sys.argv[1], sys.argv[2], sys.argv[3:]


def norm(line):
    return re.sub(r"(?<=\S)  +(?=\S)", " ", line).rstrip(" ")


foreign = 0
differing = 0
for name in files:
    before = open(f"{work}/pre-r3/{name}").read().split("\n")
    cut = open(f"{work}/post-r3-cut/{name}").read().split("\n")
    final = open(f"{tracker}/{name}").read().split("\n")
    allowed = set(before) | set(cut) | {norm(line) for line in cut}
    for number, line in enumerate(final, 1):
        if line not in allowed:
            foreign += 1
            print(f"not from round 3: {name}:{number}: {line[:200]}")
    if len(final) != len(cut):
        print(f"line count differs: {name}: cut {len(cut)}, final {len(final)}")
    for number, (a, b) in enumerate(zip(cut, final), 1):
        if a != b:
            differing += 1
            source = "round-3 input" if b in before else "whitespace of the cut text"
            print(f"differs from the cut text: {name}:{number} ({source})")
print(f"{len(files)} pages, lines not from round 3: {foreign}, lines differing from the cut text: {differing}")
