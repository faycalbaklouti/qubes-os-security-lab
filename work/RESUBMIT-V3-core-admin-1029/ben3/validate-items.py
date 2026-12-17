
import hashlib, json, os, sys
d = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/ben3/queue"
for f in sorted(os.listdir(d)):
    it = json.load(open(os.path.join(d, f)))
    print("==", it["id"], it["kind"], it["target"], "priority", it["priority"], "lane", it["lane"])
    for p in it["planned"]:
        ok = os.path.exists(p)
        h = hashlib.sha256(open(p, "rb").read()).hexdigest() if ok else None
        want = (it.get("planned_sha256") or {}).get(os.path.basename(p))
        print("  planned", p, "exists" if ok else "MISSING", "sha-ok" if (want is None or want == h) else "SHA-MISMATCH")
    if it["kind"] == "pr-revision":
        b = it["bundle"]
        print("  bundle sha-ok", hashlib.sha256(open(b, "rb").read()).hexdigest() == it["bundle_sha256"], "head", it["head_commit"][:12], "tree", it["tree_hash"][:12], "proof exists", os.path.isdir(it["proof"]))
    print("  after", it.get("after"), "depends_on", it.get("depends_on"))
