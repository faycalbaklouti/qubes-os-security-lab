#!/usr/bin/env python3
"""Print the named top-level C functions from a source file, verbatim, with #line markers.

usage: extract-fn.py file.c Function1 [Function2 ...]
"""
import re
import sys

path, names = sys.argv[1], sys.argv[2:]
lines = open(path, encoding="utf-8").read().splitlines()
fname = path.rsplit("/", 1)[-1]
for name in names:
    pat = re.compile(r"^[A-Za-z_].*\b" + re.escape(name) + r"\s*\(")
    start = next(i for i, l in enumerate(lines)
                 if pat.match(l) and not l.rstrip().endswith(";"))
    end = next(i for i in range(start, len(lines)) if lines[i] == "}")
    print(f'#line {start + 1} "{fname}"')
    print("\n".join(lines[start:end + 1]))
