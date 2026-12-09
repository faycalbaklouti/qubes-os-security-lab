#!/usr/bin/env python3
"""Verbatim source-bound C extractor for Lane 12 (Split-GPG, QWT, Windows PV Drivers).

Extracts top-level C function/struct/enum definitions, macro definitions, or the
verbatim Split-GPG multiplex.c 8-byte header read() loop from read-only upstream
sources, emitting #line directives so compiler diagnostics, DWARF debug info, and
ASan/UBSan reports map directly to the original upstream file and line numbers.
"""
import os
import re
import sys

sys.dont_write_bytecode = True
os.environ["PYTHONDONTWRITEBYTECODE"] = "1"

DECL_LINE = re.compile(r"[A-Za-z_][A-Za-z0-9_ \t*(),]*")


def code_map(src: str):
    depth = [None] * (len(src) + 1)
    d, i, n = 0, 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("//", i):
            j = src.find("\n", i)
            i = n if j < 0 else j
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


def declaration_start(src: str, start: int) -> int:
    while start > 0:
        prev = src.rfind("\n", 0, start - 1) + 1
        line = src[prev:start - 1].rstrip("\r")
        if not line.strip() or not DECL_LINE.fullmatch(line) or line.rstrip().endswith((";", "{", "}")):
            break
        start = prev
    return start


def find_fn(src: str, name: str):
    depth = code_map(src)
    for m in re.finditer(r"\b" + re.escape(name) + r"\s*[\(\[]", src):
        if depth[m.start()] != 0:
            continue
        j = m.end()
        while j < len(src) and not (depth[j] is not None and src[j] in "{;"):
            j += 1
        if j >= len(src) or src[j] != "{":
            continue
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
    raise ValueError(f"Definition of {name!r} not found")


def find_type(src: str, keyword: str, tag: str):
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
    raise ValueError(f"Definition of {keyword} {tag} not found")


def clean_msvc_pragmas(text: str) -> str:
    return re.sub(
        r"(?m)^[ \t]*#pragma[ \t]+(warning|prefast)\b.*$",
        "/* MSVC pragma stripped */",
        text,
    )


def extract_items(src: str, display_path: str, names) -> str:
    chunks = []
    for name in names:
        if re.fullmatch(r"(struct|enum|union):\w+", name):
            kw, tag = name.split(":", 1)
            start, end = find_type(src, kw, tag)
        else:
            start, end = find_fn(src, name)
        lineno = src.count("\n", 0, start) + 1
        body = clean_msvc_pragmas(src[start:end])
        chunks.append(f"#line {lineno} \"{display_path}\"\n{body}\n")
    return "\n".join(chunks)


def extract_macros(src: str, display_path: str, macro_names) -> str:
    lines = src.split("\n")
    out = []
    for name in macro_names:
        pat = re.compile(r"^\s*#\s*define\s+" + re.escape(name) + r"\b")
        for idx, line in enumerate(lines):
            if pat.match(line):
                end = idx
                while lines[end].rstrip("\r").endswith("\\"):
                    end += 1
                out.append(f"#line {idx + 1} \"{display_path}\"")
                out.extend(x.rstrip("\r") for x in lines[idx:end + 1])
                break
        else:
            raise ValueError(f"#define {name} not found in {display_path}")
    return "\n".join(out) + "\n"


def extract_splitgpg_hdr_loop(src: str, display_path: str) -> str:
    marker_start = "total_read_len=0;"
    marker_end = "/* header sanitization begin */"
    i = src.find(marker_start)
    j = src.find(marker_end, i if i >= 0 else 0)
    if i < 0 or j < 0:
        raise ValueError("Could not find Split-GPG header read loop markers in multiplex.c")
    line_start = src.rfind("\n", 0, i) + 1
    lineno = src.count("\n", 0, line_start) + 1
    body = src[line_start:j].rstrip()
    return f"#line {lineno} \"{display_path}\"\n{body}\n"
