#!/usr/bin/env python3
import subprocess, json
REPO = "/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214/work/qubes-core-admin"
def git(*a):
    return subprocess.run(["git", "-C", REPO] + list(a), capture_output=True, text=True).stdout
out = []
for l in git("log", "--no-merges", "--format=%H%x09%an%x09%s", "a1bc31ab89..up/release4.3").splitlines():
    sha, an, subj = l.split("\t", 2)
    if subj.startswith("version "):
        continue
    cands = [c for c in git("log", "--format=%H", "--fixed-strings", "--grep=" + subj, "up/main").split() if git("log", "-1", "--format=%s", c).strip() == subj]
    out.append({"rel": sha[:10], "author": an, "subject": subj, "main": cands[0] if cands else None})
print(json.dumps(out))
