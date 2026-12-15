#!/usr/bin/env python3
"""Compare a rewritten proof README with its base version.

Usage: guard.py <repo> <base-commit> <path/to/README.md> [exceptions.tsv]
Exit 1 when a fenced block, code span, number or link of the base page is
neither in the new page nor in the exception list, or when an added fenced
block is not found in a file of the same folder.
"""
import os
import re
import subprocess
import sys

FENCE = re.compile(r"^(```|~~~)([^\n]*)\n(.*?)^\1[ \t]*$", re.S | re.M)
SPAN = re.compile(r"(?<!`)(`+)(?!`)(.+?)(?<!`)\1(?!`)", re.S)
LINK = re.compile(r"\]\(([^)\s]+)\)")
URL = re.compile(r"https?://[^\s)>\]`\"']+")
NUM = re.compile(r"(?<![a-z_])[#~+\-]?\d[\w.,:/%x+\-]*")


def fences(text):
    return [m.group(3) for m in FENCE.finditer(text)]


def strip_fences(text):
    return FENCE.sub("\n", text)


def spans(text):
    out = []
    for m in SPAN.finditer(strip_fences(text)):
        s = m.group(2).strip()
        if s:
            out.append(" ".join(s.split()))
    return out


def norm(text):
    return " ".join(text.split())


def numbers(text):
    t = strip_fences(text)
    t = SPAN.sub(" ", t)
    t = LINK.sub("] ", t)
    t = URL.sub(" ", t)
    out = []
    for m in NUM.finditer(t):
        tok = m.group(0).rstrip(".,:;-/+")
        tok = tok.lstrip("+-~")
        if re.search(r"\d", tok):
            out.append(tok)
    return out


def links(text):
    t = strip_fences(text)
    found = [m.group(1) for m in LINK.finditer(t)]
    found += [u.rstrip(".,;:") for u in URL.findall(t)]
    return found


def load_exceptions(path):
    exc = {}
    if path and os.path.exists(path):
        for ln in open(path, encoding="utf-8"):
            ln = ln.rstrip("\n")
            if not ln or ln.startswith("#"):
                continue
            tok, _, reason = ln.partition("\t")
            exc[tok] = reason or "(no reason given)"
    return exc


def find_excerpt(block, folder):
    want = [ln for ln in block.split("\n")]
    while want and not want[-1].strip():
        want.pop()
    parts, cur = [], []
    for ln in want:
        if ln.strip() == "[...]":
            if cur:
                parts.append(cur)
            cur = []
        else:
            cur.append(ln)
    if cur:
        parts.append(cur)
    if not parts:
        return None
    for root, _dirs, files in os.walk(folder):
        for name in sorted(files):
            if name.endswith((".png", ".bin", ".webm", ".rpm", ".gz")):
                continue
            p = os.path.join(root, name)
            if os.path.basename(p) == "README.md":
                continue
            try:
                src = open(p, encoding="utf-8", errors="replace").read().split("\n")
            except OSError:
                continue
            pos, ok = 0, True
            for part in parts:
                hit = -1
                for i in range(pos, len(src) - len(part) + 1):
                    if src[i:i + len(part)] == part:
                        hit = i
                        break
                if hit < 0:
                    ok = False
                    break
                pos = hit + len(part)
            if ok:
                return os.path.relpath(p, folder)
    return None


def main():
    repo, base, path = sys.argv[1:4]
    exc = load_exceptions(sys.argv[4] if len(sys.argv) > 4 else None)
    old = subprocess.run(["git", "-C", repo, "show", "%s:%s" % (base, path)], capture_output=True, text=True,
                         check=True).stdout
    new = open(os.path.join(repo, path), encoding="utf-8").read()
    new_norm = norm(new)
    problems, used = [], set()

    new_blocks = fences(new)
    for b in fences(old):
        if b not in new_blocks:
            problems.append("FENCE  base block not byte-identical in the new page: %r" % b[:70])
    folder = os.path.dirname(os.path.join(repo, path))
    old_blocks = fences(old)
    for b in new_blocks:
        if b in old_blocks:
            continue
        src = find_excerpt(b, folder)
        if src:
            print("EXCERPT ok   %-40s <- %r" % (src, b.split("\n")[0][:60]))
        else:
            problems.append("EXCERPT added block not found in any file of the folder: %r" % b[:70])

    def check(kind, items):
        seen = set()
        for tok in items:
            if tok in seen:
                continue
            seen.add(tok)
            if tok in new or norm(tok) in new_norm:
                continue
            if tok in exc:
                used.add(tok)
                continue
            problems.append("%-6s missing: %r" % (kind, tok))

    check("SPAN", spans(old))
    check("NUM", numbers(old))
    check("LINK", links(old))
    for tok in exc:
        if tok not in used:
            print("NOTE   unused exception: %r" % tok)
    for tok in sorted(used):
        print("EXC    %r: %s" % (tok, exc[tok]))
    for p in problems:
        print(p)
    print("guard: %d problem(s), %d exception(s) used  %s" % (len(problems), len(used), path))
    sys.exit(1 if problems else 0)


main()
