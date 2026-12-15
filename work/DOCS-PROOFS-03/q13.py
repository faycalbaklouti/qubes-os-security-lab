import json, os, glob, re, time
S = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT"
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
def nodes(x):
    if isinstance(x, dict): return x.get("nodes", [])
    return x or []
def login(a):
    return a.get("login") if isinstance(a, dict) else a
idx = json.load(open(os.path.join(S, "INDEX.json")))
print("taken_at", idx.get("taken_at"))
names = ["QubesOS__qubes-core-admin-client__545","QubesOS__qubes-core-admin-client__546","QubesOS__qubes-core-admin-client__547","QubesOS__qubes-core-admin-client__548",
 "QubesOS__qubes-core-admin-linux__246","QubesOS__qubes-core-admin-linux__250","QubesOS__qubes-core-admin-linux__251","QubesOS__qubes-core-admin-linux__253","QubesOS__qubes-core-admin-linux__254","QubesOS__qubes-core-admin-linux__255",
 "QubesOS__qubes-core-admin__1000","QubesOS__qubes-core-admin__1005","QubesOS__qubes-core-admin__1006","QubesOS__qubes-core-admin__1007","QubesOS__qubes-core-admin__1010"]
CUT = "2026-12-15T09:00:00Z"
for n in names:
    p = os.path.join(S, n + ".json")
    if not os.path.exists(p):
        print("##", n, "NOT IN SNAPSHOT"); continue
    d = json.load(open(p))
    cs = []
    for c in nodes(d.get("commits")):
        c = c.get("commit", c)
        cs.append(((c.get("oid") or "")[:12], c.get("committedDate")))
    print("##", n, "| state", d.get("state"), "| draft", d.get("isDraft"), "| head", (d.get("headRefOid") or "")[:12], "| updated", d.get("updatedAt"), "| merged", d.get("mergedAt"), "| closed", d.get("closedAt"), "| title", d.get("title"))
    print("   commits", cs)
    for c in nodes(d.get("comments")):
        if (c.get("createdAt") or "") >= CUT or (c.get("updatedAt") or "") >= CUT:
            print("   COMMENT", login(c.get("author")), c.get("createdAt"), repr((c.get("body") or "")[:900]))
    for r in nodes(d.get("reviews")):
        if (r.get("submittedAt") or "") >= CUT:
            print("   REVIEW", login(r.get("author")), r.get("state"), r.get("submittedAt"), repr((r.get("body") or "")[:500]))
# index entries for issues linked from the pages
want = re.compile(r"qubes-issues/issues/(9323|8188|9890|10926|11318|11317|11359|11373|11407|10392|11404)$")
for it in idx.get("items", []):
    if want.search(it.get("url", "")):
        print("IDX", it.get("url"), it.get("type"), it.get("state"), it.get("updatedAt"), it.get("title"))
print("== queue files changed since", CUT)
cut = time.mktime(time.strptime(CUT, "%Y-%m-%dT%H:%M:%SZ")) - time.timezone
pat = re.compile(r"1000|1005|1006|1007|1010|255|254|253|251|250|545|546|547|548|246|9323|8188|9890|10926|10392|U9|U25|IF5|IF6|IF7|U3-|U1b|U1-sub", re.I)
for d in ["items","claimed","done","held","verdicts","prejudge"]:
    for p in sorted(glob.glob(os.path.join(Q, d, "*"))):
        st = os.stat(p)
        if st.st_mtime >= cut and pat.search(os.path.basename(p)):
            print(" ", d, os.path.basename(p), time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(st.st_mtime)))
