import hashlib, json, os, sys
ok = True
for f in sys.argv[1:]:
    it = json.load(open(f))
    paths = list(it.get("planned", [])) + [it["body_file"]] + ([it["bundle"]] if it.get("bundle") else []) + [it["proof"]]
    for p in paths:
        if not os.path.exists(p):
            ok = False
            print("MISSING", it["id"], p)
    for name, want in it.get("planned_sha256", {}).items():
        p = [x for x in it["planned"] if x.endswith("/" + name)][0]
        got = hashlib.sha256(open(p, "rb").read()).hexdigest()
        if got != want:
            ok = False
            print("HASH", it["id"], name, got, want)
    if it.get("bundle"):
        got = hashlib.sha256(open(it["bundle"], "rb").read()).hexdigest()
        if got != it["bundle_sha256"]:
            ok = False
            print("BUNDLE HASH", got)
    for key in ("id", "lane", "kind", "target", "planned", "notes", "not_before", "priority"):
        if key not in it:
            ok = False
            print("KEY", it["id"], key)
    print(it["id"], it["kind"], it["target"], it.get("in_reply_to", ""), it["priority"])
print("ALL_OK" if ok else "PROBLEMS")
