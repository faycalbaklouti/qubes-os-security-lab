#!/usr/bin/env python3
"""release4.3 backports (a1bc31ab89..d092db8b) without a patch-id twin on main: compare added/removed lines with the main original."""
import re, subprocess, sys
REPO = "/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214/work/qubes-core-admin"
def git(*a):
    return subprocess.run(["git", "-C", REPO] + list(a), capture_output=True, text=True).stdout
plus = [l.split()[1] for l in git("cherry", "up/main", "up/release4.3", "a1bc31ab89").splitlines() if l.startswith("+")]
def changes(sha):
    out = git("show", "--format=", "--unified=0", sha)
    add, rem, files = [], [], []
    for l in out.splitlines():
        if l.startswith("diff --git"):
            files.append(l.split(" b/")[-1])
        elif l.startswith("+++") or l.startswith("---") or l.startswith("@@") or l.startswith("index "):
            continue
        elif l.startswith("+"):
            add.append(l[1:].strip())
        elif l.startswith("-"):
            rem.append(l[1:].strip())
    return add, rem, files
for sha in plus:
    subj = git("log", "-1", "--format=%s", sha).strip()
    body = git("log", "-1", "--format=%b", sha)
    author = git("log", "-1", "--format=%an", sha).strip()
    m = re.search(r"cherry picked from commit ([0-9a-f]{7,40})", body)
    orig = m.group(1) if m else None
    if not orig:
        cands = git("log", "--format=%H", "--fixed-strings", "--grep=" + subj, "up/main").split()
        cands = [c for c in cands if git("log", "-1", "--format=%s", c).strip() == subj]
        orig = cands[0] if cands else None
    if subj.startswith("version ") or orig is None:
        print("%s %-22s | %s | original on main: %s" % (sha[:10], author[:22], subj, "n/a (release-only commit)" if orig is None else orig[:10]))
        if orig is None and not subj.startswith("version "):
            a, r, f = changes(sha)
            print("    release-only change: files=%s +%d -%d" % (f, len(a), len(r)))
            for x in a[:12]:
                print("      + " + x[:150])
        continue
    a1, r1, f1 = changes(sha)
    a2, r2, f2 = changes(orig)
    only_rel_add = [x for x in a1 if x not in a2 and x]
    only_main_add = [x for x in a2 if x not in a1 and x]
    only_rel_rem = [x for x in r1 if x not in r2 and x]
    only_main_rem = [x for x in r2 if x not in r1 and x]
    same = not (only_rel_add or only_main_add or only_rel_rem or only_main_rem)
    print("%s %-22s | %s | main %s | files rel=%d main=%d | %s" % (sha[:10], author[:22], subj[:70], orig[:10], len(f1), len(f2),
          "same added/removed lines (context differs)" if same else "DIFFERS: +rel-only %d, +main-only %d, -rel-only %d, -main-only %d" % (len(only_rel_add), len(only_main_add), len(only_rel_rem), len(only_main_rem))))
    if not same:
        fs = sorted(set(f1) ^ set(f2))
        if fs:
            print("    files only on one side: %s" % fs)
        for tag, lst in (("+rel-only", only_rel_add), ("+main-only", only_main_add), ("-rel-only", only_rel_rem), ("-main-only", only_main_rem)):
            for x in lst[:6]:
                print("    %s: %s" % (tag, x[:160]))
            if len(lst) > 6:
                print("    %s: ... %d more" % (tag, len(lst) - 6))
