#!/usr/bin/env python3
"""Build the public proof folder from the lane's raw files, applying one documented rename to scripts and logs alike.

Usage: prep_proof.py <lane dir> <proof dir>
"""
import pathlib
import re
import shutil
import sys

RENAMES = [
    ("/root/completion-20261212/IF10-6829-REWORK", "/root/test-6829"),
    ("/srv/qubes-lab/runs/IF10-6829-REWORK", "/srv/test-6829"),
    ("e2e-if10rw-", "test-"),
    ("P=e2e-if10rw\n", "P=test\n"),
    ("echo if10rw > /dev/udp", "echo test > /dev/udp"),
    ("if10rw seq=", "test seq="),
    ("IF10-6829-REWORK", "6829-v2"),
    ("localhost/if10rw-f41", "localhost/f41-test"),
]
COPY = [
    ("work/labout/scripts", "scripts/lab"),
    ("work/labout/chain-main2.sh", "scripts/lab/chain-main2.sh"),
    ("work/scripts", "scripts/build-and-checks"),
    ("work/Containerfile.f41", "scripts/build-and-checks/Containerfile.f41"),
    ("work/labout/logs", "logs"),
    ("work/logs/unit.log", "checks/unit.log"),
    ("work/logs/lint.log", "checks/lint.log"),
    ("work/logs/build-rpm.log", "checks/build-rpm.log"),
    ("work/logs/rpmbuild-2.if10rwfix.log", "checks/rpmbuild-fix.log"),
    ("work/logs/overlap.log", "checks/open-pr-overlap-and-release4.3.log"),
    ("fix/qubes-core-admin-6829-v2.patch", "qubes-core-admin-6829-v2.patch"),
    ("fix/backport-v4.3.53.patch", "backport-v4.3.53.patch"),
    ("proof/must-keep-working.md", "must-keep-working.md"),
]


def rename(text):
    for old, new in RENAMES:
        text = text.replace(old, new)
    return text


def main():
    lane, proof = map(pathlib.Path, sys.argv[1:3])
    if proof.exists():
        shutil.rmtree(proof)
    for src, dst in COPY:
        s, d = lane / src, proof / dst
        files = [s] if s.is_file() else sorted(p for p in s.rglob("*") if p.is_file())
        for f in files:
            out = d if s.is_file() else d / rename(str(f.relative_to(s)))
            out.parent.mkdir(parents=True, exist_ok=True)
            data = f.read_bytes()
            try:
                out.write_text(rename(data.decode("utf-8")))
            except UnicodeDecodeError:
                out.write_bytes(data)
    left = {}
    for f in sorted(proof.rglob("*")):
        if f.is_file():
            for m in re.findall(r"[\w./-]*if10[\w./-]*", f.read_text(errors="replace"), re.I):
                left.setdefault(m, set()).add(str(f.relative_to(proof)))
    print("lane tags left after the rename (RPM release tags and payload strings are expected):")
    for k, v in sorted(left.items()):
        print("  %-40s %s" % (k, ", ".join(sorted(v))[:150]))


if __name__ == "__main__":
    main()
