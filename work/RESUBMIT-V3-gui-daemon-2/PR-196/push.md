# Push notes for the judge: QubesOS/qubes-gui-daemon#196, revision of 16 Dec 2026

Kind `[bug:low]`, no security claim. Rework of an already submitted PR, not paced (user, 16 Dec: "we want all already submitted brought to the same standard, no pacing on that").

## What is pushed

1 commit(s) that replace the PR's head `bd2b839cbe816bb15254ffb40c36cec220674ed1` (21 insertions and 11 deletions on 4d8c2519).

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/PR-196/qubes-gui-daemon-196.bundle`, ref `refs/heads/fix/net-workarea-short-read`, sha256 `9d84703f16c56b3879737d649bc5f3bfb772993ce12da21ad9ed7cbafcbb497a`; it needs `4d8c2519ec70` |
| Head commit (unsigned) | `d14b8cb2bf0f6d972374ed8fe0a3e779dc66d5f0` |
| Tree, as reviewed in the shape round | `be36f272f4bca0e947555bb4b0b7cc5b51994b6c` |
| Parent of the first commit | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`, unchanged on 16 Dec 06:41 UTC) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Diff against `main` | 1 file changed, 21 insertions(+), 11 deletions(-) |
| Branch and base | `fix/net-workarea-short-read` on the fork, base `main` |
| Title | changes to `xside: read _NET_WORKAREA from its start [bug:low]` (title.txt) |
| Body | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/PR-196/body.md` |
| Commit messages | `PR-196/commit-msg-d14b8cb2.txt` |

## Steps

1. Re-read the PR. Expected: open, head `bd2b839c`, no review, no comment (snapshot of 16 Dec 06:16 UTC). If anybody has written since, stop: their request comes first and goes back to a lane.
2. Fetch the bundle into a clone of the fork (`git fetch <bundle> fix/net-workarea-short-read`), check out `FETCH_HEAD`, and compare `git rev-parse 'HEAD^{tree}'` with the tree above and every commit's author and committer with the identity above.
3. Sign every commit (`git rebase --exec 'git commit --amend --no-edit -S' 4d8c2519`); the tree must not change, and each message must equal its `commit-msg-*.txt` with no `Co-authored-by` line.
4. `git push --force-with-lease=fix/net-workarea-short-read:bd2b839cbe816bb15254ffb40c36cec220674ed1 <fork> HEAD:fix/net-workarea-short-read` (force-push: the PR's commits are replaced and nobody has reviewed them).
5. Publish `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/proof-for-publish/QubesOS__qubes-gui-daemon__196-revision/` as `proofs/QubesOS__qubes-gui-daemon__196-revision/` and put the permalink of its README.md where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-gui-daemon__196-revision/README.md.
6. Replace the body with `PR-196/body.md` and the title with `PR-196/title.txt`. No comment: nobody asked anything.
