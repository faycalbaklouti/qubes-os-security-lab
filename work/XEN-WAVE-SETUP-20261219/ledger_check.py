#!/usr/bin/env python3
"""Check a finder's LEDGER.tsv against the function list of its chunk.

usage: ledger_check.py CHUNK_ID LEDGER.tsv [--base DIR]

The chunk's functions come from DIR/chunks/CHUNK_ID.tsv (DIR defaults to the
directory of this script). LEDGER.tsv has eight tab-separated columns:

  function  start  end  callers  untrusted inputs  checks  verdict  reason

A header line starting with "function" and lines starting with "#" are
skipped. Write "path:function" in the first column when the chunk has two
functions of that name in different files.

Every function of the chunk needs exactly one row whose start and end lines
are within 3 lines of the chunk's (and start <= end), with a verdict in
{clean, lead, unreachable, not-built} and non-empty callers, inputs, checks
and reason. "none" is accepted for inputs, and for callers and checks only
when the verdict is unreachable or not-built; other placeholders ("todo",
"?", "-", "n/a", ...) are refused everywhere. A not-built verdict is refused
for a function the build compiled (built=yes in the chunk list). A row
matches the function of that name whose lines are nearest to its own, so
when a chunk has two functions of one name, a second row for the same one is
EXTRA and the other is MISSING.

Prints MISSING, EXTRA and BAD lines, then OK or FAIL; exits 0 or 1.
"""
import argparse
import csv
import os
import sys
from dataclasses import dataclass, field

VERDICTS = {"clean", "lead", "unreachable", "not-built"}
PLACEHOLDERS = {"", "none", "-", "n/a", "na", "?", "todo", "tbd", "unknown"}
LINE_SLACK = 3
COLUMNS = 8


@dataclass
class Function:
    path: str
    name: str
    start: int
    end: int
    built: str

    def label(self):
        return f"{self.path}:{self.name} {self.start}-{self.end}"


@dataclass
class Result:
    chunk: str
    rows: int = 0
    missing: list = field(default_factory=list)
    extra: list = field(default_factory=list)
    bad: list = field(default_factory=list)

    @property
    def ok(self):
        return not (self.missing or self.extra or self.bad)


def load_chunk(base, chunk_id):
    path = os.path.join(base, "chunks", chunk_id + ".tsv")
    with open(path, newline="") as f:
        rows = list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))
    return [Function(r["path"], r["function"], int(r["start"]), int(r["end"]), r.get("built", ""))
            for r in rows]


def read_ledger(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        for no, line in enumerate(f, 1):
            line = line.rstrip("\r\n")
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            cells = line.split("\t")
            if cells[0].strip().lower() == "function":
                continue
            yield no, [c.strip() for c in cells]


def parse_int(text):
    try:
        return int(text)
    except ValueError:
        return None


def field_problems(cells, fn):
    name, start, end, callers, inputs, checks, verdict, reason = cells
    problems = []
    if start > end or abs(start - fn.start) > LINE_SLACK or abs(end - fn.end) > LINE_SLACK:
        problems.append(f"lines {start}-{end}, chunk has {fn.start}-{fn.end}")
    if verdict not in VERDICTS:
        problems.append(f"verdict {verdict!r} not in {sorted(VERDICTS)}")
    dead = verdict in {"unreachable", "not-built"}
    for label, value in (("callers", callers), ("checks", checks)):
        if value.lower() in PLACEHOLDERS and not (dead and value.lower() == "none"):
            problems.append(f"{label} empty or placeholder")
    if not inputs or (inputs.lower() in PLACEHOLDERS and inputs.lower() != "none"):
        problems.append("untrusted inputs empty or placeholder")
    if reason.lower() in PLACEHOLDERS:
        problems.append("reason empty or placeholder")
    if verdict == "not-built" and fn.built == "yes":
        problems.append("verdict not-built but the build compiled this function")
    return problems


def check(chunk_id, ledger_path, base):
    functions = load_chunk(base, chunk_id)
    result = Result(chunk_id)
    matched = {}
    for no, cells in read_ledger(ledger_path):
        result.rows += 1
        where = f"line {no}"
        if len(cells) != COLUMNS:
            result.bad.append(f"{where}: {len(cells)} columns, expected {COLUMNS}")
            continue
        start, end = parse_int(cells[1]), parse_int(cells[2])
        if start is None or end is None:
            result.bad.append(f"{where}: {cells[0]}: start/end not integers")
            continue
        path, _, name = cells[0].rpartition(":")
        candidates = [i for i, fn in enumerate(functions)
                      if fn.name == name and (not path or fn.path == path)]
        if not candidates:
            result.extra.append(f"{where}: {cells[0]} {start}-{end}: not a function of {chunk_id}")
            continue
        best = min(candidates, key=lambda i: abs(functions[i].start - start) + abs(functions[i].end - end))
        if best in matched:
            result.extra.append(f"{where}: {cells[0]} {start}-{end}: second row for {functions[best].label()}")
            continue
        matched[best] = no
        problems = field_problems([cells[0], start, end] + cells[3:], functions[best])
        if problems:
            result.bad.append(f"{where}: {functions[best].label()}: " + "; ".join(problems))
    result.missing = [fn.label() for i, fn in enumerate(functions) if i not in matched]
    return result


def report(result):
    for label in result.missing:
        print(f"MISSING {label}")
    for line in result.extra:
        print(f"EXTRA {line}")
    for line in result.bad:
        print(f"BAD {line}")
    if result.ok:
        print(f"OK {result.chunk} rows={result.rows}")
    else:
        print(f"FAIL {result.chunk} missing={len(result.missing)} extra={len(result.extra)} "
              f"bad={len(result.bad)}")


def main(argv=None):
    ap = argparse.ArgumentParser(description="Check a finder LEDGER.tsv against its chunk.")
    ap.add_argument("chunk")
    ap.add_argument("ledger")
    ap.add_argument("--base", default=os.path.dirname(os.path.abspath(__file__)))
    args = ap.parse_args(argv)
    try:
        result = check(args.chunk, args.ledger, args.base)
    except FileNotFoundError as e:
        print(f"FAIL {args.chunk} cannot read {e.filename}")
        return 1
    report(result)
    return 0 if result.ok else 1


if __name__ == "__main__":
    sys.exit(main())
