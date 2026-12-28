#!/usr/bin/env python3
"""Print one C definition (function, typedef struct/enum or #define) exactly as
it appears in a git revision, so a harness can compile the driver's own text.

    extract.py GITDIR REV PATH KIND NAME

KIND is function | struct | rawstruct | define. The text is printed unchanged; nothing is
rewritten. A one line header comment records where it came from.
"""
import re
import subprocess
import sys


def git_show(gitdir, rev, path):
    return subprocess.run(["git", "-C", gitdir, "show", "%s:%s" % (rev, path)],
                          check=True, capture_output=True, text=True).stdout


def scan_balanced(lines, start):
    """Return the index of the line holding the brace that closes the first
    '{' found at or after line `start`, skipping comments, strings, chars."""
    depth = 0
    seen = False
    in_block = False
    for i in range(start, len(lines)):
        line = lines[i]
        j = 0
        while j < len(line):
            two = line[j:j + 2]
            c = line[j]
            if in_block:
                if two == "*/":
                    in_block = False
                    j += 2
                    continue
                j += 1
                continue
            if two == "/*":
                in_block = True
                j += 2
                continue
            if two == "//":
                break
            if c in "\"'":
                q = c
                j += 1
                while j < len(line) and line[j] != q:
                    j += 2 if line[j] == "\\" else 1
                j += 1
                continue
            if c == "{":
                depth += 1
                seen = True
            elif c == "}":
                depth -= 1
                if seen and depth == 0:
                    return i
            j += 1
    raise SystemExit("unbalanced braces starting at line %d" % (start + 1))


def find_function(lines, name):
    pat = re.compile(r"^%s\($" % re.escape(name))
    hits = [i for i, l in enumerate(lines) if pat.match(l)]
    if len(hits) != 1:
        raise SystemExit("%s: %d definitions found" % (name, len(hits)))
    first = hits[0]
    top = first
    while top > 0 and lines[top - 1].strip() != "":
        top -= 1
    brace = first
    while not lines[brace].startswith("{"):
        brace += 1
    end = scan_balanced(lines, brace)
    return top, end


def find_struct(lines, name):
    pat = re.compile(r"^typedef (struct|enum) %s \{" % re.escape(name))
    hits = [i for i, l in enumerate(lines) if pat.match(l)]
    if len(hits) != 1:
        raise SystemExit("%s: %d definitions found" % (name, len(hits)))
    return hits[0], scan_balanced(lines, hits[0])


def find_rawstruct(lines, name):
    pat = re.compile(r"^struct %s \{" % re.escape(name))
    hits = [i for i, l in enumerate(lines) if pat.match(l)]
    if len(hits) != 1:
        raise SystemExit("%s: %d definitions found" % (name, len(hits)))
    return hits[0], scan_balanced(lines, hits[0])


def find_define(lines, name):
    pat = re.compile(r"^#define\s+%s\b" % re.escape(name))
    hits = [i for i, l in enumerate(lines) if pat.match(l)]
    if len(hits) != 1:
        raise SystemExit("%s: %d definitions found" % (name, len(hits)))
    end = hits[0]
    while lines[end].rstrip().endswith("\\"):
        end += 1
    return hits[0], end


def main():
    gitdir, rev, path, kind, name = sys.argv[1:6]
    lines = git_show(gitdir, rev, path).split("\n")
    top, end = {"function": find_function, "struct": find_struct,
                "define": find_define, "rawstruct": find_rawstruct}[kind](lines, name)
    print("/* %s:%s lines %d-%d (%s %s) */" % (rev, path, top + 1, end + 1, kind, name))
    print("\n".join(lines[top:end + 1]))


if __name__ == "__main__":
    main()
