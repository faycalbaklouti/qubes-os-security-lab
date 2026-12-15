# Push steps for QubesOS/qubes-core-admin#1024 (for the judge)

What goes out: two commits written again on the PR's base, one per hang: `backup: close the target's stdin before waiting for it` (the reported hang, `Fixes QubesOS/qubes-issues#9739`), then `backup: report write errors when the send queue is full`. They replace the PR's head 255e6b4f on branch `fix/backup-target-vm-hang` of faycalbaklouti/qubes-core-admin with one
force-push. The PR body is written again from FACTS.md by the prose step and posted in the same
step. Don't push without the new body.

Before the push: publish `proof-for-publish/QubesOS__qubes-core-admin__1024` from the lane dir (its README
passes `style-check --kind issue`), so that the new body can link it.

1. Re-read the PR in full (body, comments, reviews, head). Stop and hold the item if the head is no
   longer 255e6b4f, or if a person has commented or reviewed since 15 Dec 09:58 UTC.
2. In a clone that has upstream `main`, fetch the branch from the bundle:

       git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-w2c/PR-1024/qubes-core-admin-1024-revision.bundle w2c-1024
       git checkout -B fix/backup-target-vm-hang FETCH_HEAD

3. Check before signing:

       git rev-parse 'HEAD~1^{tree}' 'HEAD^{tree}'   # must print a66a3dcfcf625971de17e01ea9eedabfb4c73299 and 250e367ed3c8a4e22a6cd2415d6bbb89cc84184e
       git log --format='%an <%ae>' d6f47cb4..HEAD   # faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, twice
       git log --format=%B d6f47cb4..HEAD | grep -c -i 'co-authored-by'   # must print 0

4. Sign both commits with C639016166787AC6, which keeps both trees, and check them again:

       git rebase --force-rebase --gpg-sign=C639016166787AC6 d6f47cb4
       git rev-parse 'HEAD~1^{tree}' 'HEAD^{tree}'   # still the two trees above
       git log --format='%h %G? %an %s' d6f47cb4..HEAD   # G for both commits

5. Push once:

       git push --force-with-lease=fix/backup-target-vm-hang:255e6b4fd54d8cf0d7dda82e5ff7d8394370e1b1 git@github.com:faycalbaklouti/qubes-core-admin.git HEAD:fix/backup-target-vm-hang

6. Title: `backup: don't hang on errors when writing to a qube [bug:mid]`, as on the PR; FACTS.md
   (section Title) leaves a wider title to the prose step. Body: from `PR-1024/FACTS.md`, checked with D6 and
   `style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "<title>"`.

Tree of the shape round: 250e367ed3c8a4e22a6cd2415d6bbb89cc84184e (`COUNCIL/RESUBMIT-CODE-core-admin-w2c-PR1024/round-5/TREE.txt`). Any edit after that needs a
new shape round.
