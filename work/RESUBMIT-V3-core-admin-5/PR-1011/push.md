# Push plan: QubesOS/qubes-core-admin#1011

1. Re-read the PR: head must still be `a64b06faa969526518283c7f308504b3cb766ddb`, no review or comment by a person since 16 Dec 05:11 UTC.
   Otherwise stop and send the item back to the lane.
2. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-5/PR-1011/qubes-core-admin-1011.bundle refs/heads/fix/refuse-running-duplicate-ip`; check
   `git rev-parse FETCH_HEAD` = `17885ad070b11a79b26e5a34073904bff0eca13b` and `git rev-parse FETCH_HEAD^{tree}` = `1639582a813d90a49a97c4634d232844aa784698` (the tree of the
   shape round, COUNCIL/RESUBMIT-V3-core-admin-5-PR-1011/round-2/TREE.txt). The base is `a9419362`; don't rebase.
3. Sign the 2 commits as the judge does (author and committer stay faycalbaklouti
   <133955468+faycalbaklouti@users.noreply.github.com>); the tree after signing must still be `1639582a813d90a49a97c4634d232844aa784698`.
4. Force-push to `faycalbaklouti/qubes-core-admin` branch `fix/refuse-running-duplicate-ip`.
5. Set the title to "Refuse to start a qube with an IP in use on its netvm [bug:low]" (title.txt) and the body to body.md (proof links already point at the published proof page).
6. No reply: no maintainer asked for this change.
