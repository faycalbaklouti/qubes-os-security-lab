# push.md: QubesOS/qubes-gui-agent-windows#15 (pr-revision, message-only)

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-gui-agent-windows/pull/15 |
| branch | `fix/screen-grants-size` (our fork), force-push |
| base | `master` `e32cf3a072f760793d6d1440830a6216ca95faf8` |
| PR head seen | `582914b63b483b152e00bcb162e5f7d548975f27` (snapshot 2026-12-16T04:07:35Z) |
| new head | `8de86425b46c49328182379765c15116c7f6432a`, one commit, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned (judge signs), no trailers |
| tree | `8c30669529b5ca649e7c070cfc5ed9d5d230a2e7`, the same as the PR head and as the shape round (COUNCIL/RESUBMIT-V3-gui-agent-windows-PR-15/round-2) |
| bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-agent-windows/PR-15/qubes-gui-agent-windows-15.bundle`, `refs/heads/fix/screen-grants-size`, prerequisite e32cf3a0 |

The code doesn't change. `git diff 582914b63b483b152e00bcb162e5f7d548975f27 8de86425b46c49328182379765c15116c7f6432a` is empty, and only the commit message differs. After the push:
1. Edit the title to the contents of `title.txt` (`Use capture size for screen grants [bug:mid]`).
2. Replace the body with `body.md` in place (PROOF_URL -> proof permalink).

Before pushing:
```
git ls-remote https://github.com/QubesOS/qubes-gui-agent-windows refs/pull/15/head   # still 582914b63b483b152e00bcb162e5f7d548975f27
git ls-remote https://github.com/QubesOS/qubes-gui-agent-windows refs/heads/master   # e32cf3a0, or #15 still merges cleanly
```
Check also that nobody has commented or reviewed after 2026-12-10T18:48:52Z (omeg's approval). A force-push may dismiss the approval, depending on branch protection. The tree is the one he approved. No reply is owed.
