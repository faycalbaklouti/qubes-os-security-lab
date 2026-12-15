#!/usr/bin/env python3
import json, os, sys

RAW, OUT = sys.argv[1], sys.argv[2]


def load(name):
    return json.load(open(os.path.join(RAW, name + ".json")))


def who(obj):
    user = obj.get("user") or obj.get("actor") or {}
    return "%s (%s)" % (user.get("login"), obj.get("author_association", "-"))


def events(timeline):
    rows = []
    for ev in timeline:
        kind = ev.get("event")
        when = ev.get("created_at") or ev.get("submitted_at") or (ev.get("committer") or {}).get("date")
        actor = (ev.get("actor") or ev.get("user") or {}).get("login") or (ev.get("committer") or {}).get("name")
        extra = ""
        if kind in ("labeled", "unlabeled"):
            extra = ev["label"]["name"]
        elif kind == "renamed":
            extra = "%r -> %r" % (ev["rename"]["from"], ev["rename"]["to"])
        elif kind == "cross-referenced":
            src = ev["source"]["issue"]
            extra = "from %s (%s, %s) %s" % (src["html_url"], src["state"], src["user"]["login"], src["title"])
        elif kind == "committed":
            extra = "%s %s" % (ev["sha"][:12], ev["message"].splitlines()[0])
        elif kind in ("commented", "reviewed"):
            extra = "%s %s" % (ev.get("html_url"), (ev.get("state") or ""))
        elif kind in ("assigned", "unassigned"):
            extra = (ev.get("assignee") or {}).get("login", "")
        elif kind in ("milestoned", "demilestoned"):
            extra = (ev.get("milestone") or {}).get("title", "")
        elif kind in ("head_ref_force_pushed", "closed", "reopened", "merged", "referenced"):
            extra = str(ev.get("commit_id") or ev.get("state_reason") or "")
        elif kind in ("issue_type_added", "issue_type_changed"):
            extra = json.dumps(ev.get("issue_type") or {})[:120]
        rows.append("- %s | %s | %s | %s" % (when, kind, actor, extra))
    return rows


def render(title, item, comments, timeline, reviews=None, review_comments=None):
    out = ["# %s" % title, "",
           "- url: %s" % item["html_url"],
           "- title: %s" % item["title"],
           "- state: %s%s" % (item["state"], " (draft)" if item.get("draft") else ""),
           "- author: %s" % who(item),
           "- created: %s, updated: %s, closed: %s" % (item["created_at"], item["updated_at"], item.get("closed_at")),
           "- labels: %s" % ", ".join(l["name"] for l in item.get("labels", [])),
           "- assignees: %s" % ", ".join(a["login"] for a in item.get("assignees", [])),
           "- comments: %s" % item.get("comments")]
    if "head" in item:
        out += ["- head: %s %s" % (item["head"]["label"], item["head"]["sha"]),
                "- base: %s %s" % (item["base"]["label"], item["base"]["sha"]),
                "- mergeable_state: %s, merged: %s, commits: %s, changed_files: %s, +%s -%s" % (
                    item.get("mergeable_state"), item.get("merged"), item.get("commits"), item.get("changed_files"),
                    item.get("additions"), item.get("deletions"))]
    out += ["", "## Body", "", item.get("body") or "(empty)", ""]
    out += ["## Comments (%d)" % len(comments), ""]
    for c in comments:
        out += ["### %s, %s (edited %s)" % (who(c), c["created_at"], c["updated_at"]), "", c["html_url"], "", c["body"], ""]
    if reviews is not None:
        out += ["## Reviews (%d)" % len(reviews), ""]
        for r in reviews:
            out += ["### %s, %s, %s" % (who(r), r.get("submitted_at"), r.get("state")), "", r.get("html_url", ""), "", r.get("body") or "(no body)", ""]
        out += ["## Inline review comments (%d)" % len(review_comments), ""]
        for c in review_comments:
            out += ["### %s, %s, %s:%s" % (who(c), c["created_at"], c.get("path"), c.get("line")), "", c["html_url"], "", c["body"], ""]
    out += ["## Timeline (%d events)" % len(timeline), ""] + events(timeline) + [""]
    return "\n".join(out)


meta = json.load(open(os.path.join(RAW, "fetch-meta.json")))
head = "Fetched anonymously from the GitHub REST API at %s.\n\n" % meta["fetched_at"]
open(os.path.join(OUT, "thread-11414.md"), "w").write(head + render(
    "QubesOS/qubes-issues#11414", load("issue-11414"), load("issue-11414-comments"), load("issue-11414-timeline")))
open(os.path.join(OUT, "thread-1033.md"), "w").write(head + render(
    "QubesOS/qubes-core-admin#1033", load("pr-1033"), load("pr-1033-comments"), load("pr-1033-timeline"),
    load("pr-1033-reviews"), load("pr-1033-review-comments")))
print("rendered", meta["fetched_at"])
