# Push steps for QubesOS/qubes-core-admin#1022 (for the judge)

What goes out: one commit with the same tree as the PR's head (6b71803c) and a new commit message; code and test are unchanged. It replaces the PR's head c15d3ca2 on branch `fix/admin-events-features-request` of faycalbaklouti/qubes-core-admin with one
force-push. The PR body is written again from FACTS.md by the prose step and posted in the same
step. Don't push without the new body.

1. Re-read the PR in full (body, comments, reviews, head). Stop and hold the item if the head is no
   longer c15d3ca2, or if a person has commented or reviewed since 14 Dec 20:02 UTC.
2. In a clone that has upstream `main`, fetch the branch from the bundle:

       git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-w2c/PR-1022/qubes-core-admin-1022-revision.bundle w2c-1022
       git checkout -B fix/admin-events-features-request FETCH_HEAD

3. Check before signing:

       git rev-parse 'HEAD^{tree}'          # must print 6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265
       git log --format='%an <%ae>' d6f47cb4..HEAD   # faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
       git log --format=%B d6f47cb4..HEAD | grep -c -i 'co-authored-by'   # must print 0

4. Sign with C639016166787AC6, which keeps the tree, and check the tree again:

       git commit --amend --no-edit -S
       git rev-parse 'HEAD^{tree}'          # still 6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265

5. Push once:

       git push --force-with-lease=fix/admin-events-features-request:c15d3ca229fe20f78dc8081f69bd0a73686f367f git@github.com:faycalbaklouti/qubes-core-admin.git HEAD:fix/admin-events-features-request

6. Title: `api/admin: do not send features-request on admin.Events [bug:mid]`. Body: from `PR-1022/FACTS.md`, checked with D6 and
   `style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "<title>"`.

Tree of the shape round: 6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265 (`COUNCIL/RESUBMIT-CODE-core-admin-w2c-PR1022/round-4/TREE.txt`). Any edit after that needs a
new shape round.
