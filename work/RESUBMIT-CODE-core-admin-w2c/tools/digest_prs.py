#!/usr/bin/env python3
import json, os, sys
OUT = sys.argv[1]
for n in [int(x) for x in sys.argv[2:]]:
    d = os.path.join(OUT, "PR-%d" % n, "live")
    pr = json.load(open(os.path.join(d, "pr.json")))
    print("=" * 100)
    print("PR #%d: %s" % (n, pr["title"]))
    print("state=%s draft=%s merged=%s mergeable=%s mergeable_state=%s" % (pr["state"], pr["draft"], pr["merged"], pr.get("mergeable"), pr.get("mergeable_state")))
    print("author=%s created=%s updated=%s" % (pr["user"]["login"], pr["created_at"], pr["updated_at"]))
    print("base=%s %s  head=%s %s" % (pr["base"]["ref"], pr["base"]["sha"], pr["head"]["label"], pr["head"]["sha"]))
    print("commits=%d additions=%d deletions=%d changed_files=%d comments=%d review_comments=%d" % (pr["commits"], pr["additions"], pr["deletions"], pr["changed_files"], pr["comments"], pr["review_comments"]))
    print("labels=%s assignees=%s reviewers=%s" % ([l["name"] for l in pr["labels"]], [a["login"] for a in pr["assignees"]], [r["login"] for r in pr["requested_reviewers"]]))
    print("--- reviews:", json.load(open(os.path.join(d, "reviews.json"))))
    print("--- review comments:", json.load(open(os.path.join(d, "review-comments.json"))))
    print("--- issue comments:")
    for c in json.load(open(os.path.join(d, "issue-comments.json"))):
        print("  [%s] %s (%s) updated %s, %d chars: %s" % (c["created_at"], c["user"]["login"], c["user"]["type"], c["updated_at"], len(c["body"]), c["body"][:300].replace("\n", " | ")))
    print("--- timeline:")
    for e in json.load(open(os.path.join(d, "timeline.json"))):
        ev = e.get("event")
        who = (e.get("actor") or e.get("user") or e.get("author") or {})
        who = who.get("login") or who.get("name")
        when = e.get("created_at") or e.get("submitted_at") or (e.get("author") or {}).get("date")
        extra = ""
        if ev == "committed":
            extra = e["sha"][:12] + " " + e["message"].split("\n")[0] + " | author " + e["author"]["name"] + " <" + e["author"]["email"] + "> verified=" + str(e.get("verification", {}).get("verified"))
        elif ev == "cross-referenced":
            s = e["source"]["issue"]
            extra = "from %s#%s (%s) %s" % (s["repository"]["full_name"], s["number"], s["state"], s["title"])
        elif ev in ("labeled", "unlabeled"):
            extra = e["label"]["name"]
        elif ev == "renamed":
            extra = "%r -> %r" % (e["rename"]["from"], e["rename"]["to"])
        elif ev == "head_ref_force_pushed":
            extra = "force-push " + str(e.get("commit_id"))
        elif ev == "commented":
            extra = "%d chars" % len(e.get("body") or "")
        elif ev == "reviewed":
            extra = e.get("state", "") + " " + (e.get("body") or "")[:200]
        print("  [%s] %-24s %-22s %s" % (when, ev, who, extra))
