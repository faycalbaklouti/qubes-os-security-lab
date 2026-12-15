
import os, glob, re, json
RUNS = "/srv/qubes-lab/runs/completion-20261212"
MODEL = re.compile(r"(?i)(claude|fable|opus|gemini|gpt|astra|kimi|model)")
lanes = ["IF1","IF5","IF6","IF7","IF7-fix","R1-254-REWORK","REV-255-UKI","EXP-U25","EXP-U25-ver","EXP-U1b","EXP-U1b-ver","EXP-U2-ver","EXP-U3-ver","EXP-U9-ver","JQ15-U9","L1-e2e-dom0","L1-1006","L2-e2e-gui","L4-e2e-net","L8-e2e-build-boot","EXP-U1","EXP-U1-ver"]
for n in lanes:
    d = os.path.join(RUNS, n)
    if not os.path.isdir(d):
        print("==", n, "(no dir)"); continue
    files = sorted(os.listdir(d))
    tr = [f for f in files if f.endswith(".jsonl") or "transcript" in f.lower() or f in ("lane.conf","prompt.md","brief.md","BRIEF.md")]
    print("==", n, "| files:", len(files), "| transcript-ish:", tr[:8])
    p = os.path.join(d, "SUMMARY.md")
    if os.path.isfile(p):
        for i, ln in enumerate(open(p, errors="replace").read().split("\n"), 1):
            if re.search(r"(?i)(claude|fable 5|opus 5|opus-5|gemini|gpt[- ]?6|astra|kimi)", ln):
                print("   L%d: %s" % (i, ln.strip()[:330]))
