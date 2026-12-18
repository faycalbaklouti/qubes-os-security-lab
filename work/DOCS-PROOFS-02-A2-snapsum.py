
import json, os, sys
os.chdir("/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT")
names = """QubesOS__qubes-app-linux-split-gpg2__43 QubesOS__qubes-app-linux-split-gpg__125 QubesOS__qubes-app-linux-split-ssh__3 QubesOS__qubes-app-linux-usb-proxy__65 QubesOS__qubes-app-linux-usb-proxy__66 QubesOS__qubes-app-yubikey__25 QubesOS__qubes-builder-archlinux__83 QubesOS__qubes-builder-gentoo__15 QubesOS__qubes-builderv2__272 QubesOS__qubes-builderv2__277 QubesOS__qubes-core-admin-addon-whonix__32 QubesOS__qubes-core-admin-client__541 QubesOS__qubes-core-admin-client__543 QubesOS__qubes-core-admin-client__544 QubesOS__qubes-core-admin-client__545 QubesOS__qubes-issues__11398 QubesOS__qubes-issues__11396 QubesOS__qubes-issues__11366 QubesOS__qubes-issues__11390""".split()
for n in names:
    p = n + ".json"
    if not os.path.exists(p):
        print("MISSING", n); continue
    d = json.load(open(p))
    print("=" * 100)
    print(n, "| keys:", ",".join(sorted(d.keys()))[:300])
    for k in ("title","state","createdAt","mergedAt","closedAt","isDraft","headRefName","headRefOid","baseRefName","updatedAt"):
        if k in d: print("  ", k, "=", d[k])
    commits = d.get("commits") or []
    if isinstance(commits, dict): commits = commits.get("nodes", [])
    for c in commits[-6:]:
        cc = c.get("commit", c)
        print("   commit", cc.get("oid", cc.get("sha", ""))[:12], (cc.get("messageHeadline") or cc.get("message","")).split("\n")[0][:100], cc.get("committedDate", ""))
    body = d.get("body") or ""
    print("   BODY head:", body[:400].replace("\n", " / "))
    if "PROOF" in body or "proofs/" in body:
        import re
        for m in re.findall(r"https://github.com/faycalbaklouti/qubes-os-security-lab/[^)\s]+", body)[:6]:
            print("   proof link:", m)
    comments = d.get("comments") or []
    if isinstance(comments, dict): comments = comments.get("nodes", [])
    for c in comments[-8:]:
        a = c.get("author") or {}
        print("   comment", (a.get("login") if isinstance(a, dict) else a), c.get("createdAt"), (c.get("body") or "")[:300].replace("\n", " / "))
    reviews = d.get("reviews") or []
    if isinstance(reviews, dict): reviews = reviews.get("nodes", [])
    for rv in reviews[-5:]:
        a = rv.get("author") or {}
        print("   review", (a.get("login") if isinstance(a, dict) else a), rv.get("state"), rv.get("submittedAt") or rv.get("createdAt"), (rv.get("body") or "")[:200].replace("\n", " / "))
