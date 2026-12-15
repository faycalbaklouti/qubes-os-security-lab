
import os, re
RUNS = "/srv/qubes-lab/runs/completion-20261212"
lanes = ["EXP-U9-ver","JQ15-U9","L4-e2e-net","L1-e2e-dom0","L1-1006","EXP-U9"]
for n in lanes:
    d = os.path.join(RUNS, n)
    if not os.path.isdir(d):
        print("==", n, "(no dir)"); continue
    files = sorted(os.listdir(d))
    print("==", n, "| files:", [f for f in files if f.upper() in ("SUMMARY.MD","MODELS.MD","MODEL","LANE.CONF","STATUS","NOTES.MD")])
    for f in ("lane.conf","MODELS.md","MODEL","SUMMARY.md","NOTES.md"):
        p = os.path.join(d, f)
        if os.path.isfile(p):
            t = open(p, errors="replace").read()
            if f in ("lane.conf","MODEL"):
                print("   ", f, ":", t.strip()[:120])
            else:
                for i, ln in enumerate(t.split("\n"), 1):
                    if re.search(r"(?i)(claude|fable 5|opus 5|opus-5|gemini|gpt[- ]?6|astra|kimi|model)", ln):
                        print("   %s L%d: %s" % (f, i, ln.strip()[:300]))
