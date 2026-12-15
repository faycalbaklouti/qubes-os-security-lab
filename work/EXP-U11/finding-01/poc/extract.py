#!/usr/bin/env python3
"""Extract C function / array definitions verbatim from a source file, by name.

Usage: extract.py SOURCE-FILE DISPLAY-PATH NAME [NAME...]

Each definition is printed from the start of the line holding its name through the
matching closing brace (plus a trailing ';' for initializers), preceded by a #line
directive so compiler and sanitizer reports point at DISPLAY-PATH:line of the
original upstream file. Only top-level definitions are matched (a '{' must come
before any ';' after the name), so prototypes and calls are skipped. When the name starts
a line (Xen PV driver style), the return type and annotation lines directly above it
("static NTSTATUS", "_Check_return_", ...) are included as well. A NAME of the form
struct:TAG, enum:TAG or union:TAG extracts that type definition, including a typedef
around it ("typedef struct TAG { ... } NAME, *PNAME;")."""
import re
import sys


def code_map(src):
    """Return per-index brace depth, with comments and literals marked as None."""
    depth = [None] * (len(src) + 1)
    d, i, n = 0, 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("//", i):
            j = src.find("\n", i)
            j = n if j < 0 else j
            i = j
            continue
        if src.startswith("/*", i):
            j = src.find("*/", i + 2)
            i = n if j < 0 else j + 2
            continue
        if c in "\"'":
            j = i + 1
            while j < n and src[j] != c:
                j += 2 if src[j] == "\\" else 1
            i = j + 1
            continue
        depth[i] = d
        if c == "{":
            d += 1
        elif c == "}":
            d -= 1
        i += 1
    depth[n] = d
    return depth


DECL_LINE = re.compile(r"[A-Za-z_][A-Za-z0-9_ \t*(),]*")


def declaration_start(src, start):
    """Move start up over the lines of return type / annotations above a name at column 0."""
    while start > 0:
        prev = src.rfind("\n", 0, start - 1) + 1
        line = src[prev:start - 1].rstrip("\r")
        if not line.strip() or not DECL_LINE.fullmatch(line) or line.rstrip().endswith((";", "{", "}")):
            break
        start = prev
    return start


def extract(src, name):
    depth = code_map(src)
    for m in re.finditer(r"\b" + re.escape(name) + r"\s*[\(\[]", src):
        if depth[m.start()] != 0:
            continue
        j = m.end()
        while j < len(src) and not (depth[j] is not None and src[j] in "{;"):
            j += 1
        if j >= len(src) or src[j] != "{":
            continue  # prototype / declaration
        k, d = j, 0
        while k < len(src):
            if depth[k] is not None:
                if src[k] == "{":
                    d += 1
                elif src[k] == "}":
                    d -= 1
                    if d == 0:
                        break
            k += 1
        end = k + 1
        rest = src[end:end + 3]
        if rest.lstrip(" ").startswith(";"):
            end = src.index(";", end) + 1
        start = src.rfind("\n", 0, m.start()) + 1
        if start == m.start():
            start = declaration_start(src, start)
        return start, end
    sys.exit(f"extract.py: definition of '{name}' not found")


def extract_type(src, keyword, tag):
    depth = code_map(src)
    for m in re.finditer(r"\b" + keyword + r"\s+" + re.escape(tag) + r"\s*\{", src):
        if depth[m.start()] != 0:
            continue
        k, d = m.end() - 1, 0
        while k < len(src):
            if depth[k] is not None:
                if src[k] == "{":
                    d += 1
                elif src[k] == "}":
                    d -= 1
                    if d == 0:
                        break
            k += 1
        while k < len(src) and not (depth[k] is not None and src[k] == ";"):
            k += 1
        start = src.rfind("\n", 0, m.start()) + 1
        return start, k + 1
    sys.exit(f"extract.py: definition of '{keyword} {tag}' not found")


def main():
    path, display, names = sys.argv[1], sys.argv[2], sys.argv[3:]
    src = open(path, encoding="utf-8", errors="surrogateescape").read()
    for name in names:
        if re.fullmatch(r"(struct|enum|union):\w+", name):
            start, end = extract_type(src, *name.split(":"))
        else:
            start, end = extract(src, name)
        line = src.count("\n", 0, start) + 1
        text = src[start:end]
        # MSVC-only warning pragmas are meaningless to GCC; blank them, keeping line numbers
        text = re.sub(r"(?m)^[ \t]*#pragma[ \t]+warning\b.*$", "/* MSVC #pragma warning removed */", text)
        print(f'#line {line} "{display}"')
        print(text)
        print()


if __name__ == "__main__":
    main()
