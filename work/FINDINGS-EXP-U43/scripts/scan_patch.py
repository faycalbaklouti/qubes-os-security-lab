import re, sys
sys.path.insert(0, "/root/.omo/agent/skills/qubes-description-quality/tools")
import style_check
LEFT = re.compile(r"u43|u44|u23|perf\dbm|e2e-|/srv/|completion-2026|EXP-|FINDINGS-|\blanes\b|\baws\d?\b|\bi-0[0-9a-f]{8,}\b", re.I)
SECRET = re.compile(r"ghp_[A-Za-z0-9]{20,}|github_pat_|gho_[A-Za-z0-9]{20,}|\bsk-[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY|xox[bap]-|syt_[A-Za-z0-9]{10,}")
EMAIL = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")
cur = None
hits = []
for n, line in enumerate(open(sys.argv[1], encoding="utf-8", errors="replace"), 1):
    if line.startswith("+++ b/"):
        cur = line[6:].strip()
        continue
    if not line.startswith("+") or line.startswith("+++"):
        continue
    t = line[1:]
    for m in LEFT.finditer(t):
        hits.append((cur, n, "left", m.group(0)))
    for m in SECRET.finditer(t):
        hits.append((cur, n, "secret", m.group(0)[:12]))
    for m in EMAIL.finditer(t):
        hits.append((cur, n, "email", m.group(0)))
    for label, pat in style_check.INTERNAL:
        for m in pat.finditer(t):
            hits.append((cur, n, "internal:" + label, m.group(0)))
    for m in style_check.public_ipv4(t):
        hits.append((cur, n, "ipv4", m.group(0)))
from collections import Counter
print("hits", len(hits))
for k, v in Counter((h[0], h[2], h[3]) for h in hits).most_common(40):
    print(v, k)
