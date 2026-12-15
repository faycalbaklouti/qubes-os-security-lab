#!/usr/bin/env python3
"""Write push.md, the bundle and the judge-queue item of one PR from its final branch.

Usage: mkitem.py NUMBER    (reads tools/items.json for the per-PR facts)
The item is written to PR-<n>/item.json; the sync step copies it into the queue.
"""
import json
import os
import subprocess
import sys

L = "/srv/lanes/RESUBMIT-CODE-core-admin-w2c"
G = L + "/src/qubes-core-admin"
R = "/srv/qubes-lab/runs/completion-20261212"
LANE = "RESUBMIT-CODE-core-admin-w2c"
BASE = "d6f47cb426bfe65aff8cc444d37cde7e147d5c3d"
FORK = "faycalbaklouti/qubes-core-admin"


def git(*args, cwd=G):
    return subprocess.run(["git", *args], cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()


def main():
    number = sys.argv[1]
    facts = json.load(open(L + "/tools/items.json"))[number]
    local = "w2c-" + number
    out = "%s/PR-%s" % (L, number)
    head = git("rev-parse", local)
    tree = git("rev-parse", local + "^{tree}")
    commits = git("log", "--reverse", "--format=%H %s", BASE + ".." + local).split("\n")
    authors = set(git("log", "--format=%an <%ae> / %cn <%ce>", BASE + ".." + local).split("\n"))
    assert authors == {"faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> / "
                       "faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>"}, authors
    bodies = git("log", "--format=%B", BASE + ".." + local)
    assert "Co-authored-by" not in bodies and "Signed-off-by" not in bodies
    assert git("log", "--format=%G?", BASE + ".." + local).replace("\n", "") == "N" * len(commits)
    recorded = open("%s/round-4/TREE.txt" % facts["council_local"]).read()
    assert "tree: " + tree in recorded, "the shape round recorded another tree"
    shortstat = git("diff", "--shortstat", BASE, local)
    before = git("diff", "--shortstat", BASE, "pr/" + number)

    bundle = "qubes-core-admin-%s-revision.bundle" % number
    git("bundle", "create", "%s/%s" % (out, bundle), BASE + ".." + local)
    git("bundle", "verify", "%s/%s" % (out, bundle))

    sign = "git commit --amend --no-edit -S"
    if len(commits) > 1:
        sign = "git rebase --exec 'git commit --amend --no-edit -S' %s" % BASE[:8]
    lane_dir = "%s/%s" % (R, LANE)
    push = """# Push steps for QubesOS/qubes-core-admin#{n} (for the judge)

What goes out: {what} It replaces the PR's head {old8} on branch `{branch}` of {fork} with one
force-push. The PR body is written again from FACTS.md by the prose step and posted in the same
step. Don't push without the new body.
{extra}
1. Re-read the PR in full (body, comments, reviews, head). Stop and hold the item if the head is no
   longer {old8}, or if a person has commented or reviewed since 14 Dec 20:02 UTC.
2. In a clone that has upstream `main`, fetch the branch from the bundle:

       git fetch {lane_dir}/PR-{n}/{bundle} {local}
       git checkout -B {branch} FETCH_HEAD

3. Check before signing:

       git rev-parse 'HEAD^{{tree}}'          # must print {tree}
       git log --format='%an <%ae>' {base8}..HEAD   # faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
       git log --format=%B {base8}..HEAD | grep -c -i 'co-authored-by'   # must print 0

4. Sign with C639016166787AC6, which keeps the tree, and check the tree again:

       {sign}
       git rev-parse 'HEAD^{{tree}}'          # still {tree}

5. Push once:

       git push --force-with-lease={branch}:{old} git@github.com:{fork}.git HEAD:{branch}

6. Title: `{title}`. Body: from `PR-{n}/FACTS.md`, checked with D6 and
   `style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "<title>"`.

Tree of the shape round: {tree} (`COUNCIL/{item}/round-4/TREE.txt`). Any edit after that needs a
new shape round.
""".format(n=number, what=facts["what"], old8=facts["old_head"][:8], old=facts["old_head"], branch=facts["branch"], fork=FORK,
           lane_dir=lane_dir, bundle=bundle, local=local, tree=tree, base8=BASE[:8], sign=sign, title=facts["title"],
           extra=facts.get("push_extra", ""), item=facts["council_item"])
    open(out + "/push.md", "w").write(push)

    planned = ["%s/PR-%s/%s" % (lane_dir, number, f) for f in ["DECISION.md", "FACTS.md", "push.md", bundle, "PLAN.md"] + facts["files"]]
    planned += ["%s/%s" % (lane_dir, f) for f in facts.get("lane_files", [])]
    council = "%s/COUNCIL/%s" % (R, facts["council_item"])
    for rnd in (1, 2, 3, 4):
        planned += ["%s/round-%d/SUMMARY.md" % (council, rnd), "%s/round-%d/RESPONSES.md" % (council, rnd)]
    planned.append(council + "/round-4/TREE.txt")
    item = {
        "id": "%s-%s" % (LANE, number),
        "lane": LANE,
        "kind": "pr-revision",
        "target": "QubesOS/qubes-core-admin#" + number,
        "planned": planned,
        "proof": facts["proof"],
        "not_before": "",
        "branch": facts["branch"],
        "base": "main",
        "replaces_head": facts["old_head"],
        "head_commit": head,
        "commits": commits,
        "tree_hash": tree,
        "diff_before": before,
        "diff_after": shortstat,
        "council_record": council,
        "models": facts["models"],
        "notes": facts["notes"],
    }
    json.dump(item, open(out + "/item.json", "w"), indent=1, ensure_ascii=False)
    print("PR %s: head %s tree %s | %s -> %s | %d commit(s) | bundle ok" % (number, head[:8], tree[:8], before.strip(), shortstat.strip(), len(commits)))


if __name__ == "__main__":
    main()
