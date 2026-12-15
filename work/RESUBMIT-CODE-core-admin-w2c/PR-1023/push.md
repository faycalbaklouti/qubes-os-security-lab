# Push steps for QubesOS/qubes-core-admin#1023 (for the judge)

What goes out: one commit, written again on the PR's base by Claude Fable 5.2 (the 12 Dec commit was Gemini 4 Carbon's). It replaces the PR's head 84dc557e on branch `fix/features-request-limit` of faycalbaklouti/qubes-core-admin with one
force-push. The PR body is written again from FACTS.md by the prose step and posted in the same
step. Don't push without the new body.

Before the push: publish `proof-for-publish/QubesOS__qubes-core-admin__1023` from the lane dir (its README
passes `style-check --kind issue`), so that the new body can link it.

1. Re-read the PR in full (body, comments, reviews, head). Stop and hold the item if the head is no
   longer 84dc557e, or if a person has commented or reviewed since 14 Dec 20:02 UTC.
2. In a clone that has upstream `main`, fetch the branch from the bundle:

       git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-w2c/PR-1023/qubes-core-admin-1023-revision.bundle w2c-1023
       git checkout -B fix/features-request-limit FETCH_HEAD

3. Check before signing:

       git rev-parse 'HEAD^{tree}'          # must print 0fb89e09822be47545ee0c3ac2cf9115292731e3
       git log --format='%an <%ae>' d6f47cb4..HEAD   # faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
       git log --format=%B d6f47cb4..HEAD | grep -c -i 'co-authored-by'   # must print 0

4. Sign with C639016166787AC6, which keeps the tree, and check the tree again:

       git commit --amend --no-edit -S
       git rev-parse 'HEAD^{tree}'          # still 0fb89e09822be47545ee0c3ac2cf9115292731e3

5. Push once:

       git push --force-with-lease=fix/features-request-limit:84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd git@github.com:faycalbaklouti/qubes-core-admin.git HEAD:fix/features-request-limit

6. Title: `Limit the number of features in qubes.FeaturesRequest [bug:low]`. Body: from `PR-1023/FACTS.md`, checked with D6 and
   `style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "<title>"`.

Tree of the shape round: 0fb89e09822be47545ee0c3ac2cf9115292731e3 (`COUNCIL/RESUBMIT-CODE-core-admin-w2c-PR1023/round-4/TREE.txt`). Any edit after that needs a
new shape round.
