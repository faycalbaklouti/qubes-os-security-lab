#!/usr/bin/python3
import os, re, sys
S = "/srv/qubes-lab/runs/completion-20261212/EXP-U14-ver/proof"
bad = 0
for d in sorted(os.listdir(S)):
    p = os.path.join(S, d)
    readme = open(os.path.join(p, "README.md"), encoding="utf-8").read()
    logs = ""
    for root, _dirs, files in os.walk(os.path.join(p, "logs")):
        for f in files:
            logs += open(os.path.join(root, f), encoding="utf-8", errors="replace").read() + "\n"
    quoted = []
    for block in re.findall(r"```\n(.*?)```", readme, flags=re.S):
        quoted += [ln for ln in block.split("\n") if ln.strip()]
    missing = [ln for ln in quoted if ln not in logs]
    refs = set(re.findall(r"`((?:logs|shots|scripts|patches)/[^`]*)`", readme)) | set(re.findall(r"\]\(((?:logs|shots|scripts|patches)/[^)]*)\)", readme))
    nofile = [r for r in sorted(refs) if not os.path.exists(os.path.join(p, r))]
    print(f"{d}: {len(quoted)} quoted lines, {len(missing)} not found; {len(refs)} file references, {len(nofile)} missing")
    for ln in missing: print("   NOT IN LOGS:", ln[:160])
    for r in nofile: print("   NO FILE:", r)
    bad += len(missing) + len(nofile)
sys.exit(1 if bad else 0)
