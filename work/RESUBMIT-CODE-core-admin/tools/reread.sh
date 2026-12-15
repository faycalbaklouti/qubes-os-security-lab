#!/bin/bash
# usage: reread.sh <out dir>   (run on a host with anonymous GitHub API quota)
# Reads our five pull requests in QubesOS/qubes-core-admin anonymously: the PR, its issue comments,
# its reviews and its inline comments. Raw JSON is kept; a one-line digest per PR is printed.
set -u
out=$1; mkdir -p "$out"; cd "$out"
date -u +%FT%TZ > read-at.txt
base=https://api.github.com/repos/QubesOS/qubes-core-admin
for n in 1000 1029 1032 1033 1036; do
  curl -s -m 30 -H 'Accept: application/vnd.github+json' "$base/pulls/$n" > pr-$n-pr.json
  curl -s -m 30 -H 'Accept: application/vnd.github+json' "$base/issues/$n/comments?per_page=100" > pr-$n-issue-comments.json
  curl -s -m 30 -H 'Accept: application/vnd.github+json' "$base/pulls/$n/reviews?per_page=100" > pr-$n-reviews.json
  curl -s -m 30 -H 'Accept: application/vnd.github+json' "$base/pulls/$n/comments?per_page=100" > pr-$n-review-comments.json
done
python3 - <<'PY'
import json
for n in (1000, 1029, 1032, 1033, 1036):
    pr = json.load(open(f"pr-{n}-pr.json"))
    if "head" not in pr:
        print(n, "ERROR", str(pr)[:160]); continue
    def who(name, key):
        d = json.load(open(f"pr-{n}-{name}.json"))
        if not isinstance(d, list):
            return ["ERROR " + str(d)[:80]]
        return ["%s %s%s" % (c["user"]["login"], (c.get(key) or "")[:16], (" " + c["state"]) if "state" in c else "") for c in d]
    print(n, pr["state"], "head", pr["head"]["sha"][:8], "base", pr["base"]["sha"][:8], "updated", pr["updated_at"], "| title:", pr["title"])
    print("   issue comments:", who("issue-comments", "created_at"))
    print("   reviews:", who("reviews", "submitted_at"))
    print("   inline comments:", who("review-comments", "created_at"))
PY
cat read-at.txt
