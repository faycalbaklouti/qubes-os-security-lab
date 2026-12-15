#!/usr/bin/env python3
"""Copy text logs for publication, replacing lab names with role names.

usage: sanitize.py <src file> <dst file>
Mapping (also recorded in the proof README): the qube name prefix e2e-rev999 becomes test
(test-up, test-fw, test-work, test-dvm, test-disp, test-gone, test-gone2, test-bad), the dom0 host
name becomes dom0, the host's boot ID is removed, the shared host's lock and swap-log paths get
neutral names, and the scripts' label for one test variant ("arm") is written "run".
Lines about other people's qubes on the shared host are dropped.
"""
import re, sys

MAP = [
    ("e2e-rev999", "test"), ("another lane keeps", "someone else keeps"),
    ("/root/e2e/LOCK", "/root/test.lock"), ("/root/e2e/SWAP.log", "/root/swap.log"),
    ("three-arm", "revert-check"), ("Three-arm", "Revert-check"), ("patched_arm", "patched_run"),
    ("/root/e2e/REV-999-DEDUP", "/root/test999"), ("/srv/lanes/REV-999-DEDUP/tmp/work", "/work"),
    ("REV-999-DEDUP", "test999"), ("rev999-fc41-b", "fc41-b"), ("rev999-fc41", "fc41"),
]
HOST = re.compile(r"\bperf3bm\b")
BOOT = re.compile(r",? ?boot_id[ =][0-9a-f-]{36}")
ARMW = re.compile(r"\b(arm|Arm|ARM)(s|S)?\b")
CASE = {"arm": "run", "Arm": "Run", "ARM": "RUN"}
OTHER = re.compile(r"e2e-(?!rev999)[a-z0-9]+")

def clean(text):
    out = []
    for line in text.splitlines():
        if OTHER.search(line):
            continue
        for a, b in MAP:
            line = line.replace(a, b)
        line = HOST.sub("dom0", line)
        line = BOOT.sub("", line)
        line = ARMW.sub(lambda m: CASE[m.group(1)] + (m.group(2) or ""), line)
        out.append(line)
    return "\n".join(out) + "\n"

if __name__ == "__main__":
    src, dst = sys.argv[1:3]
    data = clean(open(src, errors="replace").read())
    open(dst, "w").write(data)
    left = [w for w in ("perf3bm", "e2e-", "REV-999", "/srv/lanes", "aws", "<local-dispvm>") if w in data]
    print(f"{dst}: {len(data.splitlines())} lines" + (f"  LEFTOVER: {left}" if left else ""))
