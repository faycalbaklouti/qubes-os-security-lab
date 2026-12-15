import glob, json, os, re
r = json.load(open("results.json"))
missing = [e for c in r["commits"] for e in c["evidence"] if not os.path.exists(e)]
missing += [e for b in r["verified_bugs"] + r["concerns"] for e in b["evidence"] if not os.path.exists(e)]
print("results.json missing evidence files:", missing)
for doc in ("review.md", "SUMMARY.md"):
    t = open(doc).read()
    for x in sorted(set(re.findall(r"`((?:logs|harness|proposed)/[^`]+)`", t))):
        pats = [x]
        m = re.search(r"\{([^}]+)\}", x)
        if m:
            pats = [x.replace(m.group(0), v) for v in m.group(1).split(",")]
        for p in pats:
            if not glob.glob(p):
                print(doc, "ref missing:", p)
print("checked")
