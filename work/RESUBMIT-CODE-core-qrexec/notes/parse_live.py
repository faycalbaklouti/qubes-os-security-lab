#!/usr/bin/env python3
import json
import sys
from pathlib import Path

d = Path(sys.argv[1])


def load(name):
    data = json.loads((d / name).read_text())
    if isinstance(data, dict) and "rate limit" in str(data.get("message", "")).lower():
        sys.exit(f"RATE LIMITED: {name} holds no data; fetch again")
    return data


print("fetched:", (d / "FETCHED").read_text().strip())
p = load("pulls_263.json")
print("state", p["state"], "| draft", p["draft"], "| merged", p["merged"],
      "| mergeable", p.get("mergeable"), p.get("mergeable_state"))
print("title:", p["title"])
print("head", p["head"]["sha"], "| base", p["base"]["ref"], p["base"]["sha"],
      "| updated", p["updated_at"])
print("assignees", [a["login"] for a in p["assignees"]],
      "| requested_reviewers", [a["login"] for a in p["requested_reviewers"]],
      "| labels", [l["name"] for l in p["labels"]])
print("comments", p["comments"], "| review_comments", p["review_comments"],
      "| commits", p["commits"], "| body chars", len(p["body"] or ""))
reviews = load("pulls_263_reviews.json")
review_comments = load("pulls_263_comments.json")
print("reviews:", len(reviews), [(r["user"]["login"], r["state"], r["submitted_at"]) for r in reviews])
print("review comments:", len(review_comments),
      [(c["user"]["login"], c["created_at"]) for c in review_comments])
people = []
for c in load("issues_263_comments.json"):
    kind = c["user"]["type"]
    print("issue comment by", c["user"]["login"], kind, c["created_at"], "updated", c["updated_at"])
    if kind != "Bot" and c["user"]["login"] != "faycalbaklouti":
        people.append((c["user"]["login"], c["created_at"]))
for r in reviews:
    if r["user"]["type"] != "Bot" and r["user"]["login"] != "faycalbaklouti":
        people.append((r["user"]["login"], r["submitted_at"]))
for c in review_comments:
    if c["user"]["type"] != "Bot" and c["user"]["login"] != "faycalbaklouti":
        people.append((c["user"]["login"], c["created_at"]))
print("texts by other people:", people or "none")
events = [(e.get("event"), (e.get("actor") or e.get("user") or {}).get("login"),
           e.get("created_at") or e.get("submitted_at")) for e in load("issues_263_timeline.json")]
print("timeline:", len(events), "events; last five:", events[-5:])
i = load("issue_10914.json")
print("issue 10914:", i["state"], [l["name"] for l in i["labels"]], "| comments", i["comments"],
      "| assignees", [a["login"] for a in i["assignees"]], "| updated", i["updated_at"])
for name in ("search_remotevm.json", "search_transport.json", "search_10914.json"):
    s = load(name)
    print(name, "total", s.get("total_count"),
          [it["html_url"].split("github.com/")[1] + " " + it["state"] for it in s.get("items", [])])
for name in ("ls-remote-upstream.txt", "ls-remote-fork.txt"):
    print(name + ":", (d / name).read_text().strip().replace("\n", " ; "))
