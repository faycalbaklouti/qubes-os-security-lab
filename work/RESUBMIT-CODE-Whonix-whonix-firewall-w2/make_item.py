#!/usr/bin/env python3
"""Build the bundle, push.md and judge-queue item for one Whonix/whonix-firewall PR revision of this lane.

usage: make_item.py PR_NUMBER BRANCH_IN_CHECKOUT OLD_HEAD PR_HEAD_BRANCH COUNCIL_ITEM SHAPE_ROUND

Run after the shape round said ship for the branch's tree. Writes into the local lane folder; the caller copies the
folder to the lab host.
"""
import json
import os
import subprocess
import sys

LANE = "RESUBMIT-CODE-Whonix-whonix-firewall-w2"
LOCAL = f"/srv/lanes/{LANE}/work/lane"
REMOTE = f"/srv/qubes-lab/runs/completion-20261212/{LANE}"
REPO = f"/srv/lanes/{LANE}/work/repo/whonix-firewall"
BASE = "919cbd6973baddadbe5de26a5b292d3c031c22db"
AUTHOR = "faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>"

pr, branch, old_head, pr_branch, council_item, shape_round = sys.argv[1:7]


def git(*args):
    return subprocess.run(["git", "-C", REPO, *args], capture_output=True, text=True, check=True).stdout.strip()


head = git("rev-parse", branch)
tree = git("rev-parse", f"{branch}^{{tree}}")
assert git("rev-parse", f"{branch}~1") == BASE, "branch must be one commit on the base"
who = git("log", "-1", "--format=%an <%ae>%n%cn <%ce>", branch).splitlines()
assert who == [AUTHOR, AUTHOR], who
message = git("log", "-1", "--format=%B", branch)
assert "Co-authored-by" not in message, "no co-author trailer"
shape_tree = open(f"/srv/lanes/council/{council_item}/round-{shape_round}/TREE.txt").read()
assert tree in shape_tree, f"tree {tree} is not the tree of the shape round"

d = f"{LOCAL}/PR-{pr}"
bundle = f"whonix-firewall-{pr}-revision.bundle"
subprocess.run(["git", "-C", REPO, "bundle", "create", f"{d}/{bundle}", f"{BASE}..{branch}"], check=True,
               capture_output=True)
verify = subprocess.run(["git", "-C", REPO, "bundle", "verify", f"{d}/{bundle}"], capture_output=True, text=True)
patch = f"{d}/0001-revision.patch"
open(patch, "w").write(git("format-patch", "-1", "--stdout", branch) + "\n")
shortstat_old = git("diff", "--shortstat", BASE, old_head)
shortstat_new = git("diff", "--shortstat", BASE, branch)

push = open(f"{LOCAL}/push-template.md").read()
for k, v in (("NUMBER", pr), ("OLD_HEAD", old_head), ("BUNDLE", f"{REMOTE}/PR-{pr}/{bundle}"), ("BRANCH", pr_branch),
             ("TREE", tree)):
    push = push.replace(k, v)
push += (f"\nBundle ref: `refs/heads/{branch}` (unsigned head {head}). Bundle check: "
         f"`{verify.stdout.strip() or verify.stderr.strip()}`.\n")
open(f"{d}/push.md", "w").write(push)
print(json.dumps({"pr": pr, "head": head, "tree": tree, "old": shortstat_old, "new": shortstat_new,
                  "bundle_ok": verify.returncode == 0}, indent=1))
