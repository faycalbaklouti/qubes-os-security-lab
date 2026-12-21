import json, os, re, glob, time
R = "/srv/qubes-lab/runs/completion-20261212"
pat = re.compile(r"\bv?pic\b|8259|vpic|special mask", re.I)
p = "/srv/qubes-lab/tracker/docs/submissions.md"
print("== submissions.md mtime", time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(os.path.getmtime(p))))
for i, line in enumerate(open(p, encoding="utf-8", errors="replace"), 1):
    if pat.search(line):
        print(i, line.rstrip()[:220])
idx = json.load(open(R + "/GITHUB-SNAPSHOT/INDEX.json"))
print("== snapshot taken_at", idx.get("taken_at") if isinstance(idx, dict) else "?")
items = idx.get("items", idx.get("entries", [])) if isinstance(idx, dict) else idx
print("snapshot entries:", len(items))
for it in items:
    t = it.get("title", "")
    if pat.search(t) or ("qubes-issues" in it.get("url", "") and re.search(r"crash", t, re.I)):
        print(it.get("url"), it.get("type"), t)
print("== JUDGE-QUEUE")
for f in sorted(glob.glob(R + "/JUDGE-QUEUE/**/*.json", recursive=True)):
    try:
        raw = open(f, encoding="utf-8", errors="replace").read()
    except Exception as e:
        print("unreadable", f, e); continue
    name = os.path.basename(f)
    hit = pat.search(name) or "XEN-QI-8" in name or pat.search(raw)
    if not hit:
        continue
    try:
        d = json.loads(raw)
    except Exception as e:
        print("bad json", f, e); continue
    if not isinstance(d, dict):
        print("non-dict", f); continue
    print(f.replace(R + "/", ""), "|", d.get("id"), "|", d.get("kind"), "|", d.get("target"), "|", (d.get("title") or "")[:120], "|", d.get("lane"))
