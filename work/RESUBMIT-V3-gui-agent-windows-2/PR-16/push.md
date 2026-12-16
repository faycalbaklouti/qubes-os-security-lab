# push.md: QubesOS/qubes-gui-agent-windows#16 (pr-revision, message-only)

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-gui-agent-windows/pull/16 |
| branch | `fix/keycode-bounds` (our fork), force-push |
| base | `master` `e32cf3a072f760793d6d1440830a6216ca95faf8` |
| PR head seen | `dc8ae589b996051196587172613a72ddc943ce24` (snapshot 2026-12-16T06:16:18Z; `git fetch refs/pull/16/head` 07:12 UTC) |
| new head | `b922f5e6312e55f1c28396451a7d7d5fe8b6eded`, one commit, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned (the judge signs), no trailers |
| tree | `28c40f8126bcf6c951ca34147380ec7ff86e199d`, the same as the PR head omeg approved and as the shape round (COUNCIL/RESUBMIT-V3-gui-agent-windows-2-PR-16/round-2) |
| bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-agent-windows-2/PR-16/qubes-gui-agent-windows-16.bundle`, `refs/heads/fix/keycode-bounds`, prerequisite e32cf3a0, sha256 `d64117d17153dad877830caa3a7d001fcafe350661ee9e8189f44cdfa62637bf` |

The code doesn't change: `git diff dc8ae589b996051196587172613a72ddc943ce24 b922f5e6312e55f1c28396451a7d7d5fe8b6eded` is empty, and only the commit message differs. After the push:
1. Change the title to the contents of `title.txt` (`Ignore keycodes outside the keymap [bug:low]`).
2. Replace the body with `body.md`, in place (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-gui-agent-windows__16/README.md becomes the proof permalink).

Before pushing:
```
git ls-remote https://github.com/QubesOS/qubes-gui-agent-windows refs/pull/16/head   # still dc8ae589b996051196587172613a72ddc943ce24
git ls-remote https://github.com/QubesOS/qubes-gui-agent-windows refs/heads/master   # e32cf3a0, or #16 still merges cleanly
```
Also check that no one but us has commented or reviewed after 2026-12-10T16:19:48Z (omeg's approval; after it there is only our CI comment of 14 Dec 04:42). Depending on branch protection, a force-push may dismiss the approval. The tree stays the one he approved. No reply is owed.

The red CI on the old head (pipeline 3181574802) was a Windows builder timeout before this component was built, already explained on the PR on 14 Dec. CI will run again on the new head.
