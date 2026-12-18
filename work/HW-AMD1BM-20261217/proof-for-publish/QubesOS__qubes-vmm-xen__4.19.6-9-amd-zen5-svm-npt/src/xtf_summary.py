#!/usr/bin/env python3
import collections
import re
import sys
from pathlib import Path

RESULT = re.compile(r"^XTF (\S+) (\S+) [\d.]+s Test result: (\w+)")
STAMP = re.compile(r"^\[[^\]]*\] ")


def reason(console):
    lines = [STAMP.sub("", l) for l in console.read_text(errors="replace").splitlines()] if console.exists() else []
    lines = [l for l in lines if l and not l.startswith(("Logfile Opened", "--- Xen Test Framework"))]
    for i, l in enumerate(lines):
        if l.startswith("Test result:"):
            before = [x for x in lines[:i] if not x.startswith("Environment:")]
            return before[-1] if before else ""
    return lines[-1] if lines else ""


def create_error(create):
    if not create.exists():
        return ""
    errs = [l for l in create.read_text(errors="replace").splitlines()
            if "error" in l.lower() and "destroy" not in l.lower() and "Non-existant" not in l]
    return errs[0] if errs else ""


def main():
    out_dirs = [Path(p) for p in sys.argv[1:]]
    counts = collections.Counter()
    rows = []
    for d in out_dirs:
        for line in (d / "results.txt").read_text().splitlines():
            m = RESULT.match(line)
            if not m:
                m2 = re.match(r"^XTF (\S+) (\S+) [\d.]+s Test result: NO_RESULT", line)
                name, env, res = (m2.group(1), m2.group(2), "NO_RESULT") if m2 else (None, None, None)
            else:
                name, env, res = m.groups()
            if not name:
                continue
            stem = f"test-{env}-{name}"
            if "~" in env:
                e, v = env.split("~", 1)
                stem = f"test-{e}-{name}~{v}"
            why = reason(d / f"{stem}.console") if res != "NO_RESULT" else create_error(d / f"{stem}.create")
            if res == "NO_RESULT" and not why and "Domain name must be specified" in (d / f"{stem}.create").read_text(errors="replace"):
                counts["replaced by the run with variations"] += 1
                continue
            counts[res] += 1
            if res == "SUCCESS":
                continue
            rows.append((name, env, res, why))
    print("| Result | Count |")
    print("|---|---|")
    for k in ("SUCCESS", "SKIP", "ERROR", "FAILURE", "NO_RESULT", "replaced by the run with variations"):
        print(f"| {k} | {counts.get(k, 0)} |")
    print()
    print("| Test | Environment | Result | Last guest line, or the `xl create` error |")
    print("|---|---|---|---|")
    for name, env, res, why in rows:
        print(f"| `{name}` | {env} | {res} | {why.replace('|', '/')} |")


if __name__ == "__main__":
    main()
