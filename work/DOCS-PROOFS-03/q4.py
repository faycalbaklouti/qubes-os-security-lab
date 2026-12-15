
import os, glob, re, json, subprocess
RUNS = "/srv/qubes-lab/runs/completion-20261212"
names = sorted(os.listdir(RUNS))
print("lane dirs:", len(names))
pat = re.compile(r"^(L[0-9]+|IF[0-9]+|EXP-U(1b|2|3|9|25)\b|R1|REV-255|REBASE-1006|JQ.*(254|255|1006|U1b|U3|U9|U25|IF1|IF5|IF6|IF7)|PX0|L1-|L2-|L4-)", re.I)
cands = [n for n in names if pat.search(n)]
print(" ".join(cands))
print()
MODEL = re.compile(r"(?i)(claude[- ]fable[- ]?[0-9.\-]*|claude[- ]opus[- ]?[0-9.\-]*|fable[- ]5[.\-]2|opus[- ]5[.\-]5|gemini[-/ ]?4[- ]?(?:carbon|neon)|gpt[- ]?6\.[0-9][- ]?astra|kimi[\w.\-]*)")
for n in cands:
    d = os.path.join(RUNS, n)
    info = []
    for f in ("lane.conf", "MODEL", "model.txt", "SUMMARY.md", "STATUS", "status.json"):
        p = os.path.join(d, f)
        if os.path.isfile(p):
            try:
                t = open(p, errors="replace").read()
            except Exception:
                continue
            ms = sorted(set(m.lower() for m in MODEL.findall(t)))
            if f == "lane.conf":
                info.append("lane.conf=" + t.strip()[:80])
            elif ms:
                info.append(f + ":" + ",".join(ms))
    print(n, "|", "; ".join(info))
