#!/usr/bin/env python3
"""Write proof/backport-equivalence.txt: the commit for main against its backport to v4.3.53, and that backport
against the one that was built into the live-tested package.

usage: backport-equivalence.py   (on the lane host; git only)
"""
import difflib, subprocess

W = "/srv/lanes/REV-999-DEDUP/tmp/work"
FILES = ("qubes/firewall.py", "qubes/vm/mix/net.py", "qubes/tests/firewall.py", "qubes/tests/vm/mix/net.py")


def sh(cmd):
    return subprocess.run(cmd, shell=True, capture_output=True, text=True, check=True).stdout


def changed(commit, path):
    out = sh(f"git -C {W}/qca show --format= --unified=0 {commit} -- {path}")
    return [l for l in out.splitlines() if l.startswith(("+", "-")) and not l.startswith(("+++", "---"))]


MAINC = sh(f"git -C {W}/rev rev-parse HEAD").strip()
BPC = sh(f"git -C {W}/bp4353 rev-parse HEAD").strip()
TESTED = sh(f"git -C {W}/qca rev-parse bp4353-tested").strip()
lines = [
    f"Commit for main:       {MAINC} (parent: main {sh(f'git -C {W}/rev rev-parse HEAD~1').strip()})",
    f"Backport to v4.3.53:   {BPC} = the same commit cherry-picked onto v4.3.53 ({sh(f'git -C {W}/qca rev-parse v4.3.53^{{commit}}').strip()})",
    f"Built and tested live: {TESTED} = the backport of the commit's earlier revision; it differs from the line above only in one test file (see below)",
    "",
    "The cherry-pick had two conflicts, both from neighbouring lines that differ on release4.3, resolved by keeping both sides:",
    "  qubes/vm/mix/net.py        release4.3 has has_firewall() right after the firewall property; the new handler follows it",
    "  qubes/tests/vm/mix/net.py  release4.3 has no 'from unittest import mock' line and a shorter test_180_shutdown",
    "",
    "Added and removed lines of each file, commit for main vs backport:",
]
for f in FILES:
    a, b = changed(MAINC, f), changed(BPC, f)
    lines.append(f"  {'identical' if a == b else 'DIFFERENT'}  {f}  ({sum(l.startswith('+') for l in a)} added, {sum(l.startswith('-') for l in a)} removed)")
    if a != b:
        lines += ["      " + l for l in difflib.unified_diff(a, b, "main", "backport", lineterm="", n=0)]
lines += ["", f"The package that was tested live was built from {TESTED[:8]}. After that run one test was removed from",
          "qubes/tests/vm/mix/net.py, one was renamed and one comment was reworded. No other file changed:", "",
          f"$ git diff --stat {TESTED[:8]} {BPC[:8]}", sh(f"git -C {W}/qca diff --stat {TESTED} {BPC}").rstrip(), "",
          f"$ git rev-parse <commit>:<file>    (blob of each file in {TESTED[:8]} | in {BPC[:8]})"]
for f in FILES:
    a, b = sh(f"git -C {W}/qca rev-parse {TESTED}:{f}").strip(), sh(f"git -C {W}/qca rev-parse {BPC}:{f}").strip()
    lines.append(f"  {'same     ' if a == b else 'different'}  {f}  {a} | {b}")
lines += ["", f"$ git diff {TESTED[:8]} {BPC[:8]}", sh(f"git -C {W}/qca diff {TESTED} {BPC}").rstrip(), "",
          f"$ git range-diff {MAINC[:8]}~1..{MAINC[:8]} {BPC[:8]}~1..{BPC[:8]}",
          sh(f"git -C {W}/qca range-diff {MAINC}~1..{MAINC} {BPC}~1..{BPC}").rstrip()]
open(f"{W}/proof/backport-equivalence.txt", "w").write("\n".join(lines) + "\n")
print("\n".join(lines))
