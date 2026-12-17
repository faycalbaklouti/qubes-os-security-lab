import hashlib, json, os, sys
ok = True
for f in sys.argv[1:]:
    it = json.load(open(f))
    for p in it["planned"] + [it["body_file"]] + ([it["title_file"]] if it.get("title_file") else []):
        if not os.path.isfile(p):
            print("MISSING", it["id"], p); ok = False
    for name, h in it.get("planned_sha256", {}).items():
        p = [x for x in it["planned"] if x.endswith("/" + name)][0]
        if hashlib.sha256(open(p, "rb").read()).hexdigest() != h:
            print("HASH", it["id"], name); ok = False
    if it.get("bundle_sha256"):
        b = [x for x in it["planned"] if x.endswith(".bundle")]
        if len(b) != 1 or hashlib.sha256(open(b[0], "rb").read()).hexdigest() != it["bundle_sha256"]:
            print("BUNDLE", it["id"]); ok = False
    if not os.path.isdir(it["proof"]):
        print("PROOF", it["id"], it["proof"]); ok = False
    assert it["priority"] == "maintainer" and it["lane"] == "RESUBMIT-V3-core-admin-1029"
    print("ok" if ok else "BAD", it["id"], it["kind"], it.get("in_reply_to", ""), it.get("after", ""), it.get("draft", ""))
print("ALL-OK" if ok else "PROBLEMS")
