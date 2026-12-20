#!/usr/bin/env python3
"""Split the in-scope files into review chunks and check the coverage.

usage: chunks.py LANE_DIR [--reclass]

r44: every G, D0 and BOOT file. r43: files not in r44's scope, files whose
diff against the r44 copy changes more than 20% of their lines, and every file
a release4.3 Qubes patch touches. A chunk holds at most about 1,500 lines and
never splits a function; small files of one directory share a chunk, and a
function longer than 1,500 lines gets a chunk of its own. A chunk's class is
the highest class among its files (G, then D0, then BOOT), and its priority
label is that of the highest-priority file among them.

Writes chunks.tsv, chunks/<id>.tsv, r43-delta.tsv, r43-diff-functions.tsv and
coverage-check.txt. With --reclass it keeps the chunk ids, files and line
ranges of the existing chunks.tsv, recomputes only its class and priority
columns from scope.tsv, checks that each chunks/<id>.tsv still lists the
functions of its ranges, and rewrites chunks.tsv and coverage-check.txt.
Exits 1 if any in-scope function is not in exactly one chunk or any chunked
file is not covered line for line.
"""
import collections
import csv
import difflib
import json
import os
import sys

MAX_LINES = 1500
DELTA_FRACTION = 0.20
PRIORITY = [("G", "hypercall", "G01 hypercall handlers"), ("G", "hvm", "G02 HVM emulation"),
            ("G", "pv", "G03 PV emulation"), ("G", "gnttab", "G04 grant tables"),
            ("G", "evtchn", "G05 event channels"), ("G", "mm", "G06 memory ops"),
            ("G", "ioreq", "G07 ioreq and dm_op"), ("G", "iommu", "G08 passthrough and IOMMU"),
            ("G", "xsm", "G09 XSM"), ("G", "core", "G10 other guest-reachable core code"),
            ("G", "tools", "G11 dom0 tools"), ("D0", None, "D0 dom0, toolstack or hardware only"),
            ("BOOT", None, "BOOT boot and firmware")]
FUNC_COLS = ["path", "function", "start", "end", "kind", "built", "qubes_patches", "dwarf_names"]
CHUNK_COLS = ["chunk id", "tree", "class", "files and line ranges", "functions", "lines", "priority"]


def read_tsv(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))


def write_tsv(path, header, rows):
    with open(path, "w") as f:
        f.write("\t".join(header) + "\n")
        for row in rows:
            f.write("\t".join(str(c) for c in row) + "\n")


def read_lines(path):
    with open(path, errors="replace") as f:
        return f.read().splitlines()


def priority_of(cls, category):
    for i, (c, cat, label) in enumerate(PRIORITY):
        if c == cls and (cat is None or cat == category):
            return i, label
    raise ValueError((cls, category))


def functions_of(tree, path):
    return [dict(r, start=int(r["start"]), end=int(r["end"]))
            for r in read_tsv(f"functions/{tree}/{path}.tsv")]


def split_file(n_lines, funcs):
    """Line ranges covering 1..n_lines, cut only between functions."""
    units = []
    for f in sorted(funcs, key=lambda f: (f["start"], f["end"])):
        if units and f["start"] <= units[-1][1]:
            units[-1][1] = max(units[-1][1], f["end"])
        else:
            units.append([f["start"], f["end"]])
    if not units:
        pieces = max(1, -(-n_lines // MAX_LINES))
        step = -(-n_lines // pieces) if n_lines else 1
        return [(s, min(s + step - 1, max(n_lines, 1))) for s in range(1, max(n_lines, 1) + 1, step)]
    ranges, start, last_end = [], 1, 0
    for us, ue in units:
        if ue - start + 1 > MAX_LINES and last_end >= start:
            ranges.append((start, last_end))
            start = last_end + 1
        if ue - start + 1 > MAX_LINES:
            ranges.append((start, ue))
            start = ue + 1
        last_end = ue
    if start <= n_lines or not ranges:
        if ranges and start > last_end and n_lines - start + 1 < MAX_LINES // 5:
            ranges[-1] = (ranges[-1][0], n_lines)
        else:
            ranges.append((start, max(n_lines, start)))
    elif ranges[-1][1] < n_lines:
        ranges[-1] = (ranges[-1][0], n_lines)
    return ranges


def changed_fraction(a_lines, b_lines):
    sm = difflib.SequenceMatcher(None, a_lines, b_lines, autojunk=False)
    same = sum(size for _, _, size in sm.get_matching_blocks())
    return len(a_lines) - same, (len(a_lines) - same) / max(len(a_lines), 1)


def norm(lines):
    return [" ".join(l.split()) for l in lines]


def load_in_scope():
    extra = {(r["tree"], r["path"]): r for r in read_tsv("meta/scope-extra.tsv")}
    in_scope = collections.defaultdict(dict)
    for r in read_tsv("scope.tsv"):
        if r["class"] in ("G", "D0", "BOOT"):
            in_scope[r["tree"]][r["path"]] = (r["class"], extra[(r["tree"], r["path"])]["category"],
                                             int(r["lines"]))
    return in_scope


def select_files(in_scope):
    """Files to chunk per tree, with the r43-delta.tsv and r43-diff-functions.tsv rows that explain the r43 choice."""
    r43_patch_lines = json.load(open("meta/r43/patch-lines.json"))
    delta_rows, diff_fn_rows, chosen = [], [], {"r44": set(in_scope["r44"]), "r43": set()}
    for path, (cls, cat, n) in sorted(in_scope["r43"].items()):
        a = read_lines(f"trees/r43/{path}")
        patches = sorted({p for ps in r43_patch_lines.get(path, {}).values() for p in ps})
        reasons = []
        if path not in in_scope["r44"]:
            status, changed, frac = ("absent from r44" if not os.path.exists(f"trees/r44/{path}")
                                     else "not in r44 scope"), n, 1.0
            reasons.append(status)
        else:
            changed, frac = changed_fraction(a, read_lines(f"trees/r44/{path}"))
            status = "in r44 scope"
            if frac > DELTA_FRACTION:
                reasons.append(f"diff vs r44 changes {frac:.0%} of its lines")
        if patches:
            reasons.append("touched by release4.3 patches " + ",".join(map(str, patches)))
        if reasons:
            chosen["r43"].add(path)
        delta_rows.append((path, n, status, changed, f"{frac:.1%}", ",".join(map(str, patches)) or "-",
                           "yes" if reasons else "no", "; ".join(reasons) or "covered by the r44 chunks"))
        if not reasons:
            b = read_lines(f"trees/r44/{path}")
            r44_funcs = {f["function"]: f for f in functions_of("r44", path)}
            for f in functions_of("r43", path):
                g = r44_funcs.get(f["function"])
                body = norm(a[f["start"] - 1:f["end"]])
                if g is None:
                    diff_fn_rows.append((path, f["function"], f"{f['start']}-{f['end']}", "-", "not in the r44 copy"))
                elif body != norm(b[g["start"] - 1:g["end"]]):
                    diff_fn_rows.append((path, f["function"], f"{f['start']}-{f['end']}",
                                         f"{g['start']}-{g['end']}", "body differs from r44"))
    return chosen, delta_rows, diff_fn_rows


def plan_chunks(in_scope, chosen):
    """[(chunk id, tree, ranges)] of the X44 and X43 chunks, numbered in priority order."""
    planned = []
    for tree, prefix in (("r44", "X44"), ("r43", "X43")):
        files = sorted(chosen[tree], key=lambda p: (priority_of(*in_scope[tree][p][:2])[0], p))
        chunks = []
        current, cur_lines, cur_dir, cur_key = [], 0, None, None
        for path in files:
            cls, cat, n = in_scope[tree][path]
            key = (cls, cat)
            funcs = functions_of(tree, path)
            if n <= MAX_LINES:
                d = os.path.dirname(path)
                if current and key == cur_key and d == cur_dir and cur_lines + n <= MAX_LINES:
                    current.append((path, 1, max(n, 1)))
                    cur_lines += n
                    continue
                if current:
                    chunks.append((cur_key, current))
                current, cur_lines, cur_dir, cur_key = [(path, 1, max(n, 1))], n, d, key
                continue
            if current:
                chunks.append((cur_key, current))
                current, cur_lines, cur_dir, cur_key = [], 0, None, None
            for s, e in split_file(n, funcs):
                chunks.append((key, [(path, s, e)]))
        if current:
            chunks.append((cur_key, current))
        chunks.sort(key=lambda c: (priority_of(*c[0])[0], c[1][0][0], c[1][0][1]))
        planned += [(f"{prefix}-{i:04d}", tree, ranges) for i, (_, ranges) in enumerate(chunks, 1)]
    return planned


def read_chunks():
    """The X44 and X43 chunks of the existing chunks.tsv as (chunk id, tree, ranges), and its other rows as they are."""
    chunks, others = [], []
    for r in read_tsv("chunks.tsv"):
        if not r["chunk id"].startswith(("X44-", "X43-")):
            others.append(tuple(r[c] for c in CHUNK_COLS))
            continue
        ranges = []
        for part in r["files and line ranges"].split(";"):
            path, _, span = part.rpartition(":")
            s, e = span.split("-")
            ranges.append((path, int(s), int(e)))
        chunks.append((r["chunk id"], r["tree"], ranges))
    return chunks, others


def chunk_functions(tree, ranges):
    return [[path] + [f[c] for c in FUNC_COLS[1:]]
            for path, s, e in ranges for f in functions_of(tree, path) if s <= f["start"] and f["end"] <= e]


def chunk_class(in_scope, tree, ranges):
    """(class, priority label) of a chunk: those of its highest-priority file, so G before D0 before BOOT."""
    _, cls, cat = min((priority_of(*in_scope[tree][p][:2])[0],) + in_scope[tree][p][:2] for p, _, _ in ranges)
    return cls, priority_of(cls, cat)[1]


def check_coverage(in_scope, chosen, chunks):
    """Errors and per-tree counts: every chosen file covered line for line, every function in exactly one chunk."""
    errors, ranges_of, seen = [], collections.defaultdict(list), collections.Counter()
    for cid, tree, ranges in chunks:
        for path, s, e in ranges:
            if path not in chosen[tree]:
                errors.append(f"{tree} {path}: in {cid}, but not a file chosen for chunking")
            ranges_of[(tree, path)].append((s, e, cid))
            for f in functions_of(tree, path):
                if s <= f["start"] and f["end"] <= e:
                    seen[(tree, path, f["function"], f["start"], f["end"])] += 1
    counts = {}
    for tree in ("r44", "r43"):
        total = once = 0
        for path in sorted(chosen[tree]):
            n = max(in_scope[tree][path][2], 1)
            pos = 1
            for s, e, cid in sorted(ranges_of[(tree, path)]):
                if s != pos:
                    errors.append(f"{tree} {path}: lines {pos}-{s - 1} not covered (or overlap) before {cid}")
                pos = e + 1
            if pos != n + 1:
                errors.append(f"{tree} {path}: coverage ends at {pos - 1}, file has {n} lines")
            for f in functions_of(tree, path):
                k = (tree, path, f["function"], f["start"], f["end"])
                total += 1
                once += seen[k] == 1
                if seen[k] != 1:
                    errors.append(f"{tree} {path}:{f['function']} {f['start']}-{f['end']} in {seen[k]} chunks")
        counts[tree] = (total, once)
    return errors, counts


def main():
    os.chdir(sys.argv[1])
    reclass = sys.argv[2:] == ["--reclass"]
    in_scope = load_in_scope()
    chosen, delta_rows, diff_fn_rows = select_files(in_scope)
    errors = []
    if reclass:
        chunks, others = read_chunks()
        for cid, tree, ranges in chunks:
            listed = [[r[c] for c in FUNC_COLS] for r in read_tsv(f"chunks/{cid}.tsv")]
            if listed != [[str(v) for v in row] for row in chunk_functions(tree, ranges)]:
                errors.append(f"chunks/{cid}.tsv does not list the functions of its ranges")
    else:
        chunks = plan_chunks(in_scope, chosen)
        os.makedirs("chunks", exist_ok=True)
        for cid, tree, ranges in chunks:
            write_tsv(f"chunks/{cid}.tsv", FUNC_COLS, chunk_functions(tree, ranges))
        others = []
        if os.path.exists("calib/chunks-calib.tsv"):
            for r in read_tsv("calib/chunks-calib.tsv"):
                others.append(tuple(r[c] for c in CHUNK_COLS))
                with open(f"calib/{r['chunk id']}.tsv") as src, open(f"chunks/{r['chunk id']}.tsv", "w") as dst:
                    dst.write(src.read())
        write_tsv("r43-delta.tsv", ["path", "lines", "r44 status", "changed lines", "changed", "qubes patches",
                                    "chunked", "reason"], delta_rows)
        write_tsv("r43-diff-functions.tsv", ["path", "function", "r43 lines", "r44 lines", "note"], diff_fn_rows)
    chunk_rows, stats = [], collections.Counter()
    for cid, tree, ranges in chunks:
        cls, label = chunk_class(in_scope, tree, ranges)
        chunk_rows.append((cid, tree, cls, ";".join(f"{p}:{s}-{e}" for p, s, e in ranges),
                           len(chunk_functions(tree, ranges)), sum(e - s + 1 for _, s, e in ranges), label))
        stats[(tree, cls)] += 1
    write_tsv("chunks.tsv", CHUNK_COLS, chunk_rows + others)
    coverage_errors, counts = check_coverage(in_scope, chosen, chunks)
    errors += coverage_errors
    with open("coverage-check.txt", "w") as f:
        for tree in ("r44", "r43"):
            f.write(f"{tree}: {len(chosen[tree])} files chunked, {counts[tree][0]} functions, "
                    f"{counts[tree][1]} in exactly one chunk, "
                    f"chunks: " + ", ".join(f"{c} {stats[(tree, c)]}" for c in ("G", "D0", "BOOT")) + "\n")
        f.write(f"errors: {len(errors)}\n")
        for e in errors:
            f.write(e + "\n")
    print(open("coverage-check.txt").read())
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
