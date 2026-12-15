# Push steps for QubesOS/qubes-core-admin#1019 (for the judge)

What goes out: one commit with the PR's two production lines unchanged, the firewall test revised and a new commit message. It replaces the PR's head 4ab58507 on branch `api-empty-payload-set` of faycalbaklouti/qubes-core-admin with one
force-push. The PR body is written again from FACTS.md by the prose step and posted in the same
step. Don't push without the new body.

1. Re-read the PR in full (body, comments, reviews, head). Stop and hold the item if the head is no
   longer 4ab58507, or if a person has commented or reviewed since 14 Dec 20:02 UTC.
2. In a clone that has upstream `main`, fetch the branch from the bundle:

       git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-w2c/PR-1019/qubes-core-admin-1019-revision.bundle w2c-1019
       git checkout -B api-empty-payload-set FETCH_HEAD

3. Check before signing:

       git rev-parse 'HEAD^{tree}'          # must print 47280d1d9b50bb7daa09331e68da5c96b7bbaebe
       git log --format='%an <%ae>' d6f47cb4..HEAD   # faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
       git log --format=%B d6f47cb4..HEAD | grep -c -i 'co-authored-by'   # must print 0

4. Sign with C639016166787AC6, which keeps the tree, and check the tree again:

       git commit --amend --no-edit -S
       git rev-parse 'HEAD^{tree}'          # still 47280d1d9b50bb7daa09331e68da5c96b7bbaebe

5. Push once:

       git push --force-with-lease=api-empty-payload-set:4ab58507bd9bac597ef6651150616e58ef10f0b0 git@github.com:faycalbaklouti/qubes-core-admin.git HEAD:api-empty-payload-set

6. Title: `Allow empty payload in firewall.Set and notes.Set [bug:mid]`. Body: from `PR-1019/FACTS.md`, checked with D6 and
   `style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "<title>"`.

Tree of the shape round: 47280d1d9b50bb7daa09331e68da5c96b7bbaebe (`COUNCIL/RESUBMIT-CODE-core-admin-w2c-PR1019/round-4/TREE.txt`). Any edit after that needs a
new shape round.
