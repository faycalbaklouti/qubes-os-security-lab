#!/usr/bin/env python3
"""Copy run logs, probe sources and scripts into a proof folder, replacing
lab names with role names, then check that no lab name is left."""
import pathlib
import re
import shutil
import sys

SUBST = [
    (re.compile(r"e2e-exp-u57-a"), "receiver-qube"),
    (re.compile(r"e2e-exp-u57-b"), "sender-qube"),
    (re.compile(r"e2e-[a-z0-9][a-z0-9-]*"), "other-lane-qube"),
    (re.compile(r"/root/e2e/EXP-U57"), "/root/recheck"),
    (re.compile(r"/root/e2e/LOCK"), "/root/recheck/LOCK"),
    (re.compile(r"/root/e2e"), "/root/recheck"),
    (re.compile(r"perf3bm"), "host-b"),
    (re.compile(r"perf2bm"), "host-a"),
    (re.compile(r"EXP-U57"), "recheck"),
    (re.compile(r"ovh"), "cost"),
]
LEFTOVER = re.compile(r"perf[23]bm|EXP-[0-9A-Z]|e2e-[a-z0-9]|/root/e2e|aws[234]?\b|qubes-lab|lab-dom0|ovh|hetzner|vultr", re.I)


def scrub(text):
    for pat, rep in SUBST:
        text = pat.sub(rep, text)
    return text


def main():
    src_logs, src_probes, dest = map(pathlib.Path, sys.argv[1:4])
    patterns = sys.argv[4:]
    (dest / "logs").mkdir(parents=True, exist_ok=True)
    (dest / "src").mkdir(parents=True, exist_ok=True)
    n = 0
    for pat in patterns:
        for f in sorted(src_logs.glob(pat)):
            (dest / "logs" / scrub(f.name)).write_text(scrub(f.read_text(errors="replace")))
            n += 1
    for f in sorted(src_probes.iterdir()):
        if f.suffix in (".c", ".sh", ".py") and f.name != "prep_publish.py":
            (dest / "src" / scrub(f.name)).write_text(scrub(f.read_text()))
    bad = []
    for f in dest.rglob("*"):
        if f.is_file():
            for i, line in enumerate(f.read_text(errors="replace").splitlines(), 1):
                if LEFTOVER.search(line):
                    bad.append(f"{f}:{i}: {line[:120]}")
    print(f"copied {n} log files")
    if bad:
        print("LEFTOVER lab names:")
        print("\n".join(bad[:50]))
        return 1
    print("no lab names left")
    return 0


if __name__ == "__main__":
    sys.exit(main())
