#!/usr/bin/env python3
"""Check that every hunk header of a unified diff matches the lines of its body.

Usage: check_hunk_counts.py PATCH...
Exits 1 on the first mismatch. Hunks of a patch that is itself inside a patch
(a quilt patch changed by a git commit) are checked by running this on both files.
"""
import re
import sys

HUNK = re.compile(r"^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@")


def check(path):
    lines = open(path, encoding="utf-8").read().split("\n")
    hunks = 0
    i = 0
    while i < len(lines):
        match = HUNK.match(lines[i])
        if not match:
            i += 1
            continue
        want_old = int(match.group(2) if match.group(2) is not None else 1)
        want_new = int(match.group(4) if match.group(4) is not None else 1)
        old = new = 0
        i += 1
        while i < len(lines) and (old < want_old or new < want_new):
            line = lines[i]
            if line.startswith("\\"):
                i += 1
                continue
            tag = line[:1]
            if tag == " " or line == "":
                old += 1
                new += 1
            elif tag == "-":
                old += 1
            elif tag == "+":
                new += 1
            else:
                break
            i += 1
        if (old, new) != (want_old, want_new):
            print(f"{path}: hunk at line {i}: header says -{want_old} +{want_new}, body has -{old} +{new}")
            return False
        hunks += 1
    print(f"{path}: {hunks} hunks, line counts match")
    return hunks > 0


if __name__ == "__main__":
    sys.exit(0 if all(check(p) for p in sys.argv[1:]) else 1)
