import json, glob, os, re
R = "/srv/qubes-lab/runs/completion-20261212"
rd = open(R + "/JUDGE-QUEUE/README.md", encoding="utf-8", errors="replace").read().splitlines()
print("README lines:", len(rd))
keep = re.compile(r"council|sha256|planned|priority|new-issue|template|proof|notes|not_before|kind|STATUS|title", re.I)
for i, l in enumerate(rd, 1):
    if keep.search(l):
        print(i, l[:300])
print("== new-issue items (keys only)")
n = 0
for f in sorted(glob.glob(R + "/JUDGE-QUEUE/**/*.json", recursive=True), key=os.path.getmtime, reverse=True):
    try:
        d = json.load(open(f))
    except Exception:
        continue
    if not isinstance(d, dict) or d.get("kind") != "new-issue" or d.get("target") != "QubesOS/qubes-issues":
        continue
    def shape(v):
        if isinstance(v, dict):
            return {k: shape(x) for k, x in v.items()}
        if isinstance(v, list):
            return [shape(v[0])] if v else []
        if isinstance(v, str):
            return v if len(v) < 70 and not v.startswith("/") else type(v).__name__ + f"[{len(v)}]"
        return v
    sh = shape(d)
    sh.pop("notes", None)
    print(f.replace(R + "/", ""))
    print(json.dumps(sh, indent=1)[:1800])
    n += 1
    if n >= 2:
        break
