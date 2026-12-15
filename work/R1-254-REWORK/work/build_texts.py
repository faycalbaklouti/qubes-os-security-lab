#!/usr/bin/env python3
"""R1-254-REWORK: build traces.md (proof) and pr-body.md (planned PR body) from the run logs.

Usage: build_texts.py <logs dir> <out dir> <proof README permalink or ->
"""
import re
import sys
from pathlib import Path

ANSI = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]|\r")
LIMIT = 65000


def clean(path):
    return ANSI.sub("", Path(path).read_text(errors="replace")).rstrip("\n")


def fold(summary, text):
    fence = "```"
    while fence in text:
        fence += "`"
    return f"<details><summary>{summary}</summary>\n\n{fence}\n{text}\n{fence}\n\n</details>\n"


def section(text, start, end=None):
    """Lines from the first line starting with `start` up to (not including) one starting with `end`."""
    lines = text.splitlines()
    out, on = [], False
    for line in lines:
        if line.startswith(start):
            on = True
        elif end and on and line.startswith(end):
            break
        if on:
            out.append(line)
    return "\n".join(out)


def one_traceback(text, log_name):
    """Keep the first FileNotFoundError traceback of the parallel-transfer case; note the identical others."""
    lines = text.splitlines()
    out, seen, dropped, in_s3 = [], False, 0, False
    for line in lines:
        if line.startswith("=== "):
            if in_s3 and dropped:
                out.append(f"    qrexec log | ({dropped} more identical tracebacks, one per transfer; "
                           f"full log: logs/{log_name})")
                dropped = 0
            in_s3 = " S3: " in line
            seen = False
        if in_s3 and seen and line.startswith("    qrexec log |"):
            if line.startswith("    qrexec log | FileNotFoundError"):
                dropped += 1
            continue
        if in_s3 and line.startswith("    qrexec log | FileNotFoundError"):
            seen = True
        out.append(line)
    return "\n".join(out)


def main():
    logs, out, url = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
    runs = [
        ("stock 4.3.26: stand-in UpdateVM cases", "e2e-stock-fake.log"),
        ("main (f2120f6): normal use with the real download script", "e2e-main-real.log"),
        ("held draft bd41250: stand-in UpdateVM cases", "e2e-bd41250-fake.log"),
        ("this commit (cda98ad): stand-in UpdateVM cases", "e2e-rework-fake.log"),
        ("this commit (cda98ad): normal use with the real download script", "e2e-rework-real.log"),
        ("main (f2120f6) again, after this commit: stand-in UpdateVM cases", "e2e-main-again-fake.log"),
        ("held draft bd41250 again, after this commit: stand-in UpdateVM cases", "e2e-bd41250-again-fake.log"),
        ("unit tests, mutants, lint and CI checks", "unit-checks.log"),
        ("key selection against the UpdateVM's own dnf (container)", "updatevm-equivalence.log"),
    ]
    parts = ["# Full traces, QubesOS/qubes-core-admin-linux#254 keyring revision (commit cda98ad)\n",
             "Each block is one log from `logs/`, with terminal colour codes removed.\n"]
    for summary, name in runs:
        p = logs / name
        if p.exists():
            parts.append(fold(f"{summary} (<code>logs/{name}</code>)", clean(p)))
        else:
            parts.append(f"(missing: logs/{name})\n")
    (out / "traces.md").write_text("\n".join(parts))

    body = (out / "pr-body-visible.md").read_text().rstrip("\n") + "\n\n"
    body += (out / "pr-body-tested.md").read_text().replace("PROOF_URL", url).rstrip("\n") + "\n\n"
    unit = clean(logs / "unit-checks.log")
    equiv = clean(logs / "updatevm-equivalence.log")
    equiv_f41 = section(equiv, "===== registry.fedoraproject.org/fedora:41",
                        "===== registry.fedoraproject.org/fedora:44")
    unit_part = "\n".join([
        section(unit, "===== 1.", "===== 2."),
        section(unit, "===== 3.", "===== 4."),
        "",
        "===== logs/updatevm-equivalence.log, Fedora 41 part, without the lines that record the UpdateVM's",
        "===== dnf command line (they are in the full log)",
        "\n".join(l for l in equiv_f41.splitlines() if not l.startswith("  UpdateVM's dnf:")),
        "\n".join(l for l in equiv.splitlines() if l.startswith(("rework:", "=====")))])
    folds = [
        fold("This PR: the stand-in UpdateVM cases", clean(logs / "e2e-rework-fake.log")),
        fold("main: the same cases",
             one_traceback(clean(logs / "e2e-main-again-fake.log"), "e2e-main-again-fake.log")),
        fold("This PR: normal use with the real download script", clean(logs / "e2e-rework-real.log")),
        fold("Tests of the key selection: unit tests, mutants, and the comparison with the UpdateVM's dnf",
             unit_part),
    ]
    tail = "Related to QubesOS/qubes-issues#11404\n\nWritten with AI assistance.\n"
    full = body + "\n".join(folds) + "\n" + tail
    (out / "pr-body.md").write_text(full)
    print(f"pr-body.md: {len(full)} characters (limit {LIMIT}); folds: "
          + ", ".join(str(len(f)) for f in folds))
    print(f"traces.md: {len((out / 'traces.md').read_text())} characters")


if __name__ == "__main__":
    main()
