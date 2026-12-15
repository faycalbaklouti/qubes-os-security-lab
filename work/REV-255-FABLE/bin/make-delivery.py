#!/usr/bin/env python3
import os
import subprocess
import sys

lane = sys.argv[1]
repo = lane + "/src/qubes-core-admin-linux"
branch = "fix/dracut-lvm-system-devices"
remote_lane = "/srv/qubes-lab/runs/completion-20261212/REV-255-FABLE"
shape_tree = "f35a6e23e7554513029fef6bdf44459b9eaecf7e"
pr_head = "696df560a7300ecc67446715da8faf8e235d60e2"
base = "f2120f69f8fa906698d994c68880c48a2ee87ddd"
patch_name = "0001-dracut-use-an-LVM-devices-file-in-the-initramfs.patch"


def git(*args):
    return subprocess.run(["git", "-C", repo, *args], check=True, capture_output=True, text=True).stdout.strip()


head = git("rev-parse", branch)
tree = git("rev-parse", branch + "^{tree}")
parent = git("rev-parse", branch + "~1")
ident = git("log", "-1", "--format=%an <%ae> | %cn <%ce> | %G?", branch)
subject = git("log", "-1", "--format=%s", branch)
if tree != shape_tree:
    sys.exit("tree %s is not the shape-reviewed tree %s" % (tree, shape_tree))
if parent != base:
    sys.exit("parent %s is not main %s" % (parent, base))
if "co-authored" in git("log", "-1", "--format=%B", branch).lower():
    sys.exit("commit message has a Co-authored-by trailer")
want = "faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>"
if ident != "%s | %s | N" % (want, want):
    sys.exit("unexpected identity or signature state: " + ident)

for old in os.listdir(lane):
    if old.startswith("0001-") and old.endswith(".patch"):
        os.remove(os.path.join(lane, old))
subprocess.run(["git", "-C", repo, "format-patch", "-1", branch, "-o", lane], check=True, capture_output=True)
bundle = lane + "/rev255-fable.bundle"
if os.path.exists(bundle):
    os.remove(bundle)
subprocess.run(["git", "-C", repo, "bundle", "create", bundle, "main.." + branch], check=True, capture_output=True)
verify = subprocess.run(["git", "-C", repo, "bundle", "verify", bundle], capture_output=True, text=True)
heads = subprocess.run(["git", "-C", repo, "bundle", "list-heads", bundle], capture_output=True, text=True).stdout.strip()
if verify.returncode != 0 or head not in heads:
    sys.exit("bundle check failed: %s %s" % (verify.stderr, heads))

push = """# Push procedure for the QubesOS/qubes-core-admin-linux#255 revision (lane REV-255-FABLE)

No fixed wait: push once this item has passed the judge's checks.

- PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/255
- State read on {read_time} (anonymous API): head faycalbaklouti:fix/dracut-lvm-system-devices = {pr_head},
  one commit on {base}; one comment (marmarek, 2026-12-13T20:45:39Z), no review; assignee marmarek.
  `main` is now {main_now}: one commit ahead of {base_short}, in vmupdate/ only, and it merges with this
  commit without a conflict.
- Revision: ONE commit that replaces {pr_head_short} (the push is a force-push with a lease):
  {head} "{subject}"
  - tree: {tree} (the tree of both shape rounds, council rounds 5 and 11; it must be unchanged after signing)
  - parent: {base} (the parent of {pr_head_short} too; don't rebase, a rebase gives another tree than the
    one that was tested and reviewed)
  - author and committer: {want}, unsigned, no Co-authored-by trailer
  - bundle: {remote_lane}/rev255-fable.bundle (refs/heads/{branch} = {head_short}; needs main {base_short})
  - patch, for reading: {remote_lane}/{patch_name}
- Council record: /srv/qubes-lab/runs/completion-20261212/COUNCIL/REV-255-FABLE/ (rounds and RESPONSES.md),
  plan {remote_lane}/PLAN.md, summary {remote_lane}/SUMMARY.md.
- Proof folder to publish first: {remote_lane}/proof-for-publish/QubesOS__qubes-core-admin-linux__255-no-hostonly/
- The queue item names the files for resubmit_apply.py (kind pr-revision: body_file, title_file, reply_file, branch,
  base, head_commit, tree_hash and this one bundle). That tool does steps 2 to 4 in one run and keeps the commit's
  parent, author, date and message. Step 1, the placeholder and step 5 stay with the judge.

Before anything: read the PR again (head, comments, reviews). If the head isn't {pr_head_short}, or anyone wrote
after 2026-12-13T20:45:39Z, stop and judge the texts again; the maintainer's latest word wins.

1. Publish the proof folder and note the permalink of its README.md:

    python3 /tmp/opencode/completion-20261212/publish_and_push.py \\
        --src {remote_lane}/proof-for-publish/QubesOS__qubes-core-admin-linux__255-no-hostonly \\
        --name QubesOS__qubes-core-admin-linux__255-no-hostonly \\
        --row "| QubesOS/qubes-core-admin-linux#255 | package installed in dom0 of Qubes OS 4.3.2 (KVM): hostonly initramfs, no-hostonly initramfs of the unified image, unified image under UEFI, second disk with an unencrypted qubes_dom0 VG | 4.3.26 and reverted boot the second disk's root, the commit boots dom0; 18 of 18 dom0 runs and 26 of 26 direct boots as expected | LINK |" \\
        --msg "proofs: add the end-to-end record for the QubesOS/qubes-core-admin-linux#255 revision"

   LINK is a Markdown link with the text README.md that points at QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md.

2. Sign and push, in a clone of faycalbaklouti/qubes-core-admin-linux with {branch} at {pr_head_short}:

    git fetch {remote_lane}/rev255-fable.bundle {branch}:rev255-fable
    git checkout rev255-fable
    test "$(git rev-parse HEAD)" = {head}
    test "$(git rev-parse 'HEAD^{{tree}}')" = {tree}
    test "$(git rev-parse HEAD~1)" = {base}
    git log -1 --format='%an <%ae> | %cn <%ce> | %G?'
    test "$(git log -1 --format=%B | grep -ci co-authored)" = 0
    GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com \\
        git commit --amend --no-edit -S'C639016166787AC6'
    test "$(git rev-parse 'HEAD^{{tree}}')" = {tree}
    git log -1 --format='%an <%ae> | %cn <%ce> | %G? | %s'
    git push --force-with-lease={branch}:{pr_head} \\
        origin HEAD:{branch}

3. Edit the PR in place: the title to pr-title.txt, the body to pr-body.md with <PROOF_URL> replaced by the README
   permalink from step 1 (the placeholder occurs once; replace it in the file before the body is judged, so the
   judged bytes are the posted ones). The suffix stays [sec:mid], the same as QubesOS/qubes-issues#11407.
4. Post reply.md as one comment on the PR.
5. Look at the pipeline on the pushed head afterwards (status `continuous-integration/pullrequest`; it took about
   9 minutes for 696df560 and passed there and on main, see logs/35-ci-state-of-pr-head.txt). The commit touches
   no file that the lint and test jobs read. If a job fails, compare it with main; a failure caused by this commit
   goes back to this lane. `policy/qubesos/maintainer-tag` stays pending until the maintainer tags; that is normal.
6. Log each action with log_action.sh.

The texts were judged by the council exactly as they are in this folder (the last round of each is named in
SUMMARY.md). A change by the judge needs one more council round (qubes-submission-council).
"""
open(lane + "/push.md", "w").write(push.format(
    read_time=sys.argv[2], main_now=sys.argv[3], pr_head=pr_head, pr_head_short=pr_head[:8], base=base, base_short=base[:8], head=head,
    head_short=head[:8], subject=subject, tree=tree, want=want, remote_lane=remote_lane, branch=branch,
    patch_name=patch_name))
print("commit %s tree %s" % (head, tree))
print("bundle heads: %s" % heads)
print(verify.stderr.strip().splitlines()[-1] if verify.stderr.strip() else "bundle verified")
