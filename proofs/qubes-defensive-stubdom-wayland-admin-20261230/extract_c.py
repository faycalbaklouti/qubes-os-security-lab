#!/usr/bin/env python3
"""Cut pieces of a C source file out unchanged, so a test can include the real code.

Usage: extract_c.py FILE [--block FIRST_LINE LAST_LINE] [--func NAME]...

--block copies from the first line that equals FIRST_LINE to the next line that
equals LAST_LINE. --func copies a function that starts at column 0 with a line
containing "NAME(" and whose body ends with a line that is exactly "}".
The pieces are printed in the order given, so the output has no dependency on
line numbers.
"""
import re
import sys


def block(lines, first, last):
    start = lines.index(first)
    end = lines.index(last, start)
    return lines[start : end + 1]


def func(lines, name):
    pattern = re.compile(r"^[A-Za-z_].*\b" + re.escape(name) + r"\(")
    for start, line in enumerate(lines):
        if pattern.match(line) and not line.rstrip().endswith(";"):
            break
    else:
        raise SystemExit(f"function {name} not found")
    # the signature may span lines, keep the storage class line above it
    if start > 0 and re.match(r"^(static|void|uint8_t|ram_addr_t)\s*$", lines[start - 1]):
        start -= 1
    end = lines.index("}", start)
    return lines[start : end + 1]


def main(argv):
    path, args = argv[1], argv[2:]
    lines = open(path, encoding="utf-8").read().split("\n")
    out = []
    i = 0
    while i < len(args):
        if args[i] == "--block":
            out += block(lines, args[i + 1], args[i + 2])
            i += 3
        elif args[i] == "--func":
            out += func(lines, args[i + 1])
            i += 2
        else:
            raise SystemExit("bad argument " + args[i])
        out.append("")
    print("\n".join(out))


main(sys.argv)
