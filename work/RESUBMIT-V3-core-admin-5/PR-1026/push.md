# Push plan: QubesOS/qubes-core-admin#1026

1. Re-read the PR: head must still be `08850ae9fd628031bb7f063fcfee0081625cd306`, no review or comment by a person since 16 Dec 05:11 UTC.
   Otherwise stop and send the item back to the lane.
2. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-5/PR-1026/qubes-core-admin-1026.bundle refs/heads/fix/paranoid-restore-policy`; check
   `git rev-parse FETCH_HEAD` = `40d5aff1c14356ac15a8e92f1452461f0cebbae9` and `git rev-parse FETCH_HEAD^{tree}` = `5adf741151a9fb1be858a96f92f698c48936e01a` (the tree of the
   shape round, COUNCIL/RESUBMIT-V3-core-admin-5-PR-1026/round-2/TREE.txt). The base is `a9419362`; don't rebase.
3. Sign the 2 commits as the judge does (author and committer stay faycalbaklouti
   <133955468+faycalbaklouti@users.noreply.github.com>); the tree after signing must still be `5adf741151a9fb1be858a96f92f698c48936e01a`.
4. Force-push to `faycalbaklouti/qubes-core-admin` branch `fix/paranoid-restore-policy`.
5. Set the title to "Allow reading default templates in paranoid mode restore [bug:high]" (title.txt) and the body to body.md (proof links already point at the published proof page).
6. No reply: no maintainer asked for this change.
