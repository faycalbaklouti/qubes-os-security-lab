#!/usr/bin/env python3
import json, sys, os
a, b = sys.argv[1], sys.argv[2]
def load(d, n):
    return json.load(open(os.path.join(d, n + ".json")))
for label, item, comments, timeline, extra in (
    ("issue 11414", "issue-11414", "issue-11414-comments", "issue-11414-timeline", []),
    ("PR 1033", "pr-1033", "pr-1033-comments", "pr-1033-timeline", ["pr-1033-reviews", "pr-1033-review-comments"]),
):
    ia, ib = load(a, item), load(b, item)
    ca, cb = load(a, comments), load(b, comments)
    ta, tb = load(a, timeline), load(b, timeline)
    print("==", label, "| state", ia["state"], "->", ib["state"], "| updated", ia["updated_at"], "->", ib["updated_at"],
          "| body same", ia["body"] == ib["body"], "| title same", ia["title"] == ib["title"],
          "| labels", [l["name"] for l in ib.get("labels", [])], "| assignees", [x["login"] for x in ib.get("assignees", [])])
    if "head" in ib:
        print("   head", ia["head"]["sha"][:12], "->", ib["head"]["sha"][:12], "| draft", ib.get("draft"), "| merged", ib.get("merged"))
    old = {c["id"] for c in ca}
    print("   comments", len(ca), "->", len(cb))
    for c in cb:
        if c["id"] not in old:
            print("   NEW COMMENT", c["user"]["login"], c["author_association"], c["created_at"], c["html_url"])
            print("   ", c["body"][:2000].replace("\n", "\n    "))
    for c in cb:
        m = [x for x in ca if x["id"] == c["id"]]
        if m and m[0]["body"] != c["body"]:
            print("   EDITED COMMENT", c["user"]["login"], c["html_url"])
    print("   timeline events", len(ta), "->", len(tb))
    for ev in tb[len(ta):]:
        print("   NEW EVENT", ev.get("created_at") or ev.get("submitted_at"), ev.get("event"), (ev.get("actor") or ev.get("user") or {}).get("login"), (ev.get("label") or {}).get("name", ""))
    for n in extra:
        print("  ", n, len(load(a, n)), "->", len(load(b, n)))
print("fetched", json.load(open(os.path.join(b, "fetch-meta.json")))["fetched_at"])
