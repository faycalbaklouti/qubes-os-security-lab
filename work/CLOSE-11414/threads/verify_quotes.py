import json, sys
raw = sys.argv[1]
ic = json.load(open(raw + "/issue-11414-comments.json"))
pc = json.load(open(raw + "/pr-1033-comments.json"))
checks = [
    ("marmarek on the issue", ic, "marmarek", "https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602", "I'd say currently it works as intended."),
    ("marmarek on the issue (question)", ic, "marmarek", "https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602", "Is it really?"),
    ("ben-grande on the PR", pc, "ben-grande", "https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7701030009", "I don't think this analysis is correct. A disposable template private volume shouldn't hold any secrets as it can be the base of multiple disposables"),
    ("marmarek on the PR", pc, "marmarek", "https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7703714228", "See my comment in the related issue."),
]
for name, comments, login, url, quote in checks:
    hit = [c for c in comments if c["html_url"] == url]
    ok = bool(hit) and hit[0]["user"]["login"] == login and quote in hit[0]["body"]
    print("OK  " if ok else "FAIL", name, "|", url, "| author", hit[0]["user"]["login"] if hit else None, "| created", hit[0]["created_at"] if hit else None, "| edited", (hit[0]["updated_at"] != hit[0]["created_at"]) if hit else None)
pr = json.load(open(raw + "/pr-1033.json"))
print("PR body promise present:", "I'll limit it in #1026 the same way before it can be merged." in pr["body"])
iss = json.load(open(raw + "/issue-11414.json"))
print("issue Expected text:", "A restored qube's `default_dispvm` can only name a disposable template restored from the same backup; otherwise it stays at the default." in iss["body"])
print("issue state", iss["state"], "| PR state", pr["state"], "| issue comments", iss["comments"], "| PR comments", pr["comments"], "review_comments", pr["review_comments"])
