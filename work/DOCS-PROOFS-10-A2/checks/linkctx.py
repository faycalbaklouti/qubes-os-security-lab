import json, os, re, sys

os.chdir("/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT")
for f in sys.argv[1:]:
    d = json.load(open(f))
    body = d.get("body") or ""
    for m in re.finditer(r"proofs/[^\s)\]>\"]+", body):
        s = max(0, m.start() - 120)
        print(f, "::", body[s:m.end() + 20].replace("\n", " "))
