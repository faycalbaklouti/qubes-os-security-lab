# Push steps for QubesOS/qubes-core-admin#1021 (for the judge)

What goes out: one commit that moves the change from `devices/block.xml` to the required-device loop of `xen.xml` and has a test of its own. It replaces the PR's head 5a27130c on branch `fix/required-block-readonly` of faycalbaklouti/qubes-core-admin with one
force-push. The PR body is written again from FACTS.md by the prose step and posted in the same
step. Don't push without the new body.

Before the push: publish `proof-for-publish/QubesOS__qubes-core-admin__1021` from the lane dir (its README
passes `style-check --kind issue`), so that the new body can link it.

1. Re-read the PR in full (body, comments, reviews, head). Stop and hold the item if the head is no
   longer 5a27130c, or if a person has commented or reviewed since 14 Dec 20:02 UTC.
2. In a clone that has upstream `main`, fetch the branch from the bundle:

       git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-w2c/PR-1021/qubes-core-admin-1021-revision.bundle w2c-1021
       git checkout -B fix/required-block-readonly FETCH_HEAD

3. Check before signing:

       git rev-parse 'HEAD^{tree}'          # must print 3fda70f6aa119a23b20da453999032558d4477e1
       git log --format='%an <%ae>' d6f47cb4..HEAD   # faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
       git log --format=%B d6f47cb4..HEAD | grep -c -i 'co-authored-by'   # must print 0

4. Sign with C639016166787AC6, which keeps the tree, and check the tree again:

       git commit --amend --no-edit -S
       git rev-parse 'HEAD^{tree}'          # still 3fda70f6aa119a23b20da453999032558d4477e1

5. Push once:

       git push --force-with-lease=fix/required-block-readonly:5a27130c142c5ffadd2ff116b97b36d43aaea3b6 git@github.com:faycalbaklouti/qubes-core-admin.git HEAD:fix/required-block-readonly

6. Title: `ext/block: attach required read-only devices read-only [bug:low]`. Body: from `PR-1021/FACTS.md`, checked with D6 and
   `style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "<title>"`.

Tree of the shape round: 3fda70f6aa119a23b20da453999032558d4477e1 (`COUNCIL/RESUBMIT-CODE-core-admin-w2c-PR1021/round-4/TREE.txt`, and
`round-5/TREE.txt` of the rerun on the same tree on 15 Dec). Any edit after that needs a
new shape round.
