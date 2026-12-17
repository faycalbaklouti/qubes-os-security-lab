
import json, re, subprocess, sys
probes = json.load(sys.stdin)
root = "/srv/qubes-lab/tracker"
files = subprocess.run(["git", "-C", root, "ls-files", "advisories", "docs", "README.md", "SECURITY.md"], capture_output=True, text=True).stdout.split()
files = [f for f in files if f.endswith(".md") and "/retracted/" not in f]
texts = {f: open(f"{root}/{f}", encoding="utf-8", errors="replace").read() for f in files}
out = {}
for k, pat in probes.items():
    rx = re.compile(pat)
    out[k] = [f for f, t in texts.items() if rx.search(t)]
out["_docs"] = [f for f in files if f.startswith("docs/")]
out["_cand"] = [f for f, t in texts.items() if re.search(r"(?i)open security findings|not fixed yet|still open upstream|upstream state|unfixed", t)]
print(json.dumps(out))
