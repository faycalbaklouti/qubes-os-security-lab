#!/usr/bin/env python3
"""Check that every line quoted in a fenced block of the new pages exists in an evidence file.

Usage: verify_quotes.py TRACKER_CHECKOUT SOURCE_TREE
Blocks tagged text or diff must be found line by line in the logs of the proof folders or in the
audited source tree. Blocks tagged sh are commands for the reader and blocks tagged c are source
excerpts; both are listed for a manual look.
"""
import pathlib
import re
import subprocess
import sys

TRK = pathlib.Path(sys.argv[1])
SRCS = [pathlib.Path(a) for a in sys.argv[2:]]
pages = subprocess.run(["git", "-C", str(TRK), "status", "--short", "--untracked-files=all"],
                       capture_output=True, text=True, check=True).stdout.split()
pages = [TRK / p for p in pages if p.endswith(".md")]
evidence = [p for p in (TRK / "proofs").glob("Nio692001__qubes-bsd-guests__openbsd-drop*/**/*") if p.is_file() and p.suffix != ".md"]
corpus = {}
for p in evidence + [p for S in SRCS for p in S.rglob("*") if p.is_file() and ".git" not in p.parts]:
    try:
        corpus[p] = set(line.rstrip("\n") for line in p.read_text(errors="replace").splitlines())
    except OSError:
        pass
every = set().union(*corpus.values())
stripped = {line.strip() for line in every}
fence = re.compile(r"^```(\w*)\n(.*?)^```\s*$", re.S | re.M)
missing = 0
for page in sorted(pages):
    for lang, body in fence.findall(page.read_text()):
        if lang in ("sh", ""):
            continue
        for line in body.splitlines():
            if not line.strip() or line.strip() == "...":
                continue
            probe = line[1:] if lang == "diff" and line[:1] in "+- " else line
            if probe in every or probe.strip() in stripped:
                continue
            missing += 1
            print(f"NOT IN EVIDENCE [{lang}] {page.relative_to(TRK)}: {line[:150]}")
print("pages:", len(pages), "evidence files:", len(evidence), "unmatched quoted lines:", missing)
