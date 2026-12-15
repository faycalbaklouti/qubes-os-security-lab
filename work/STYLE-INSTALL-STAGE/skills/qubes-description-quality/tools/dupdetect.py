#!/usr/bin/env python3
"""Small line-based clone detector for pull-request diffs.

What it measures, per pull request:
  sig_added   added lines that carry code (blank lines, comments, imports and
              trivial lines such as "else:" or ")" are dropped)
  dup_added   added lines that sit in a block of K consecutive code lines which
              occurs at least twice among the ADDED lines of the same PR
              (copy-paste inside the patch)
  dup_head    added lines that sit in a block of K consecutive code lines which
              occurs at least twice in the files as they are AFTER the change
              (copy-paste inside the patch, or a copy of code that was already
              in the file); only computed when the head files are given
Lines are normalised first: string literals become S, numbers become N and
runs of white space collapse, so a copy with other literals still matches.
Identifiers are kept, so only near-verbatim copies count. K defaults to 4.
With K=1 and min_chars=30 the same count is taken per single statement of at
least 30 characters (the same condition or call written twice).

Input is the JSON the GitHub API returns for /pulls/N/files (a list of
{filename, patch, ...}); head files are a dict {filename: text}.

Usage as a script:
  dupdetect.py files.json [headfiles.json] [K]
Prints one JSON object. Used as a module by measure_prs.py.
"""
import json
import re
import sys
from collections import defaultdict

K_DEFAULT = 4
CODE_EXT = {
    "py", "c", "h", "cc", "cpp", "hpp", "sh", "bash", "ml", "mli", "rs", "go",
    "js", "ts", "cs", "ps1", "psm1", "lua", "pl", "rb", "java", "nft", "",
}
HASH_COMMENT = {"py", "sh", "bash", "ps1", "psm1", "pl", "rb", "nft", ""}
STR_RE = re.compile(r'''("(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')''')
NUM_RE = re.compile(r"\b\d+(?:\.\d+)?\b")
WORD_RE = re.compile(r"[A-Za-z_]\w*")
TRIVIAL = {
    "return None", "return True", "return False", "return 0;", "return 1;",
    "return -1;", "} else {", "else:", "try:", "finally:", "pass", "break",
    "continue", "return", "return;", "break;", "continue;", "#endif", "#else",
    "do {", "self,", "None,", "} else", "else {",
}


SCRIPT_NAME_RE = re.compile(r"^(qubes|policy|admin)\.[A-Za-z]|^PKGBUILD\.(?!in$)")


def ext_of(path):
    base = path.rsplit("/", 1)[-1]
    if SCRIPT_NAME_RE.match(base) and base.rsplit(".", 1)[-1].lower() not in (
            "policy", "service", "rst", "md", "install", "hook"):
        return ""
    return base.rsplit(".", 1)[-1].lower() if "." in base else ""


def is_code(path):
    base = path.rsplit("/", 1)[-1]
    if base in ("Makefile", "LICENSE", "COPYING", "README", "version", "rel"):
        return False
    return ext_of(path) in CODE_EXT


def is_test(path):
    p = path.lower()
    base = p.rsplit("/", 1)[-1]
    return (
        "/tests/" in p or "/test/" in p or p.startswith("tests/")
        or p.startswith("test/") or base.startswith("test_")
        or base.startswith("test-") or "_test." in base or base == "tests.py"
        or "/testing/" in p or "/fuzz/" in p
    )


def norm(line, ext):
    s = line.strip()
    if not s:
        return None
    if ext in HASH_COMMENT:
        if s.startswith("#") and not s.startswith("#!"):
            return None
    elif s.startswith("//") or s.startswith("/*") or s.startswith("*"):
        return None
    if s.startswith("import ") or s.startswith("from ") \
            or s.startswith("#include") or s.startswith("use ") \
            or s.startswith("open "):
        return None
    s = STR_RE.sub("S", s)
    s = NUM_RE.sub("N", s)
    s = re.sub(r"\s+", " ", s)
    if s in TRIVIAL:
        return None
    if len(WORD_RE.findall(s)) < 2 and len(s) < 12:
        return None
    return s


def added_runs(patch, ext):
    runs, run, new_ln = [], [], 0
    for raw in (patch or "").split("\n"):
        if raw.startswith("@@"):
            m = re.match(r"@@ -\d+(?:,\d+)? \+(\d+)", raw)
            new_ln = int(m.group(1)) if m else 0
            if run:
                runs.append(run)
                run = []
        elif raw.startswith("+"):
            n = norm(raw[1:], ext)
            if n is not None:
                run.append((new_ln, n))
            new_ln += 1
        elif raw.startswith("-"):
            if run:
                runs.append(run)
                run = []
        elif raw.startswith("\\"):
            continue
        else:
            if run:
                runs.append(run)
                run = []
            new_ln += 1
    if run:
        runs.append(run)
    return runs


def file_lines(text, ext):
    out = []
    for i, raw in enumerate(text.split("\n"), 1):
        n = norm(raw, ext)
        if n is not None:
            out.append((i, n))
    return out


def windows(seq, k):
    for i in range(len(seq) - k + 1):
        yield i, "\n".join(x[1] for x in seq[i:i + k])


def measure(files, head=None, k=K_DEFAULT, min_chars=0):
    runs = []
    for f in files:
        path = f.get("filename", "")
        if not is_code(path) or not f.get("patch"):
            continue
        for run in added_runs(f["patch"], ext_of(path)):
            run = [x for x in run if len(x[1]) >= min_chars]
            if run:
                runs.append((path, run))
    idx_added = defaultdict(list)
    for ri, (path, run) in enumerate(runs):
        for i, w in windows(run, k):
            idx_added[w].append((ri, i))
    idx_head = defaultdict(list)
    if head:
        for path, text in head.items():
            if not is_code(path):
                continue
            seq = [x for x in file_lines(text, ext_of(path)) if len(x[1]) >= min_chars]
            for i, w in windows(seq, k):
                idx_head[w].append((path, i, seq[i][0]))

    def non_overlapping_pair(places, key_pos):
        places = sorted(places)
        for a in range(len(places)):
            for b in range(a + 1, len(places)):
                pa, pb = places[a], places[b]
                if pa[0] != pb[0] or abs(key_pos(pb) - key_pos(pa)) >= k:
                    return True
        return False

    res = {"k": k, "files": 0, "prod": {}, "test": {}, "blocks": []}
    tot = {"prod": [0, 0, 0], "test": [0, 0, 0]}
    seen_files = set()
    for ri, (path, run) in enumerate(runs):
        seen_files.add(path)
        kind = "test" if is_test(path) else "prod"
        cov_a = [False] * len(run)
        cov_h = [False] * len(run)
        partner = {}
        for i, w in windows(run, k):
            if non_overlapping_pair(idx_added[w], lambda p: p[1]):
                for j in range(i, i + k):
                    cov_a[j] = True
            if head and non_overlapping_pair(idx_head.get(w, []), lambda p: p[1]):
                for j in range(i, i + k):
                    cov_h[j] = True
                if i not in partner:
                    partner[i] = [(p[0], p[2]) for p in idx_head[w]
                                  if not (p[0] == path and p[2] == run[i][0])]
        tot[kind][0] += len(run)
        tot[kind][1] += sum(cov_a)
        tot[kind][2] += sum(cov_h)
        cov = cov_h if head else cov_a
        i = 0
        while i < len(run):
            if cov[i]:
                j = i
                while j + 1 < len(run) and cov[j + 1]:
                    j += 1
                others = partner.get(i, [])
                if not head:
                    w = "\n".join(x[1] for x in run[i:i + k])
                    others = [(runs[r][0], runs[r][1][p][0])
                              for r, p in idx_added[w] if (r, p) != (ri, i)]
                res["blocks"].append({
                    "file": path, "kind": kind, "start": run[i][0],
                    "end": run[j][0], "code_lines": j - i + 1,
                    "also_at": ["%s:%d" % o for o in others[:6]],
                    "first_line": run[i][1][:90],
                })
                i = j + 1
            else:
                i += 1
    res["files"] = len(seen_files)
    for kind in ("prod", "test"):
        s, a, h = tot[kind]
        res[kind] = {"sig_added": s, "dup_added": a, "dup_head": h if head else None}
    s = tot["prod"][0] + tot["test"][0]
    a = tot["prod"][1] + tot["test"][1]
    h = tot["prod"][2] + tot["test"][2]
    res["sig_added"] = s
    res["dup_added"] = a
    res["dup_head"] = h if head else None
    res["dup_added_pct"] = round(100.0 * a / s, 1) if s else 0.0
    res["dup_head_pct"] = round(100.0 * h / s, 1) if (s and head) else None
    res["max_block"] = max([b["code_lines"] for b in res["blocks"]] or [0])
    res["n_blocks"] = len(res["blocks"])
    return res


if __name__ == "__main__":
    files = json.load(open(sys.argv[1]))
    head = json.load(open(sys.argv[2])) if len(sys.argv) > 2 and sys.argv[2] != "-" else None
    k = int(sys.argv[3]) if len(sys.argv) > 3 else K_DEFAULT
    json.dump(measure(files, head, k), sys.stdout, indent=1)
    print()
