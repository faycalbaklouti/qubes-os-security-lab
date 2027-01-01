#!/usr/bin/env python3
"""Copy verbatim function definitions and #define lines out of a kernel source file.

    extract.py functions SRC.c name [name ...]   > out.h
    extract.py defines   SRC.h NAME [NAME ...]   > out.h

A trailing '?' on a name makes it optional: the unfixed tree does not have the functions that
a fix introduces.

Only the text of the tree that is passed in is used, so the same harness can be
built against the unfixed and the fixed tree.
"""
import re
import sys


def functions(path, names):
    text = open(path, encoding="utf-8").read()
    out = []
    for name in names:
        optional = name.endswith("?")
        name = name.rstrip("?")
        sig = re.compile(r"^(?:static\s+)?[A-Za-z_][\w \t\*]*?\b" + re.escape(name) + r"\(", re.M)
        # the definition, not a prototype: a '{' comes before the next ';'
        for m in sig.finditer(text):
            brace = text.find("{", m.end())
            semi = text.find(";", m.end())
            if brace != -1 and (semi == -1 or brace < semi):
                break
        else:
            if optional:
                continue
            sys.exit("%s: function %s not found" % (path, name))
        start = m.start()
        # keep a preceding blank-line separated comment out, take the definition only
        depth, i = 0, brace
        while True:
            c = text[i]
            if c == "{":
                depth += 1
            elif c == "}":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        out.append(text[start:i + 1])
    return "\n\n".join(out) + "\n"


def defines(path, names):
    """A trailing '?' on a name makes the define optional."""
    text = open(path, encoding="utf-8").read()
    out = []
    for name in names:
        optional = name.endswith("?")
        name = name.rstrip("?")
        m = re.search(r"^#define\s+" + re.escape(name) + r"\b.*$", text, re.M)
        if not m:
            if optional:
                continue
            sys.exit("%s: #define %s not found" % (path, name))
        out.append(m.group(0))
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    mode, path, *names = sys.argv[1:]
    sys.stdout.write({"functions": functions, "defines": defines}[mode](path, names))
