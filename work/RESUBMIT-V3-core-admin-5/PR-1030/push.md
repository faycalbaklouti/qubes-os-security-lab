# Push plan: QubesOS/qubes-core-admin#1030

1. Re-read the PR: head must still be `323a8efc729b146ee3261b18ab358bf29a030250`, no review or comment by a person since 16 Dec 05:11 UTC.
   Otherwise stop and send the item back to the lane.
2. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-5/PR-1030/qubes-core-admin-1030.bundle refs/heads/fix/8867-dom0-home-chown`; check
   `git rev-parse FETCH_HEAD` = `f1a025e3215b1883fbd961fc894ed8718ab10a49` and `git rev-parse FETCH_HEAD^{tree}` = `131973b2732bdc59159f1c3815f2a73f4ae2d516` (the tree of the
   shape round, COUNCIL/RESUBMIT-V3-core-admin-5-PR-1030/round-2/TREE.txt). The base is `a9419362`; don't rebase.
3. Sign the 3 commits as the judge does (author and committer stay faycalbaklouti
   <133955468+faycalbaklouti@users.noreply.github.com>); the tree after signing must still be `131973b2732bdc59159f1c3815f2a73f4ae2d516`.
4. Force-push to `faycalbaklouti/qubes-core-admin` branch `fix/8867-dom0-home-chown`.
5. Keep the title; set the body to body.md (proof links already point at the published proof page).
6. No reply: no maintainer asked for this change.
