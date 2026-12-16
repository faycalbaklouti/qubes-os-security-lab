# Push notes for the judge: QubesOS/qubes-gui-daemon#200, revision of 16 Dec 2026

Kind `[bug:mid]`, no security claim. Rework of an already submitted PR, not paced (user, 16 Dec: "we want all already submitted brought to the same standard, no pacing on that").

## What is pushed

2 commit(s) that replace the PR's head `91b48a02a2d0c0a47007382fb83bb1f895e35afb` (65 insertions and 45 deletions on 4d8c2519).

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/PR-200/qubes-gui-daemon-200.bundle`, ref `refs/heads/fix/pacat-cmd-flood-coalesce`, sha256 `54dfc77e2ccf99ac08be326b4a0e306ef0ae51fcbb1b060da96c32c001348d0b`; it needs `4d8c2519ec70` |
| Head commit (unsigned) | `eb8b39e46c6642f8faa308eadca7a0ec25f4622b` |
| Tree, as reviewed in the shape round | `ef5f0f0a42de734ceec6790e2cba60d2136fb5d6` |
| Parent of the first commit | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`, unchanged on 16 Dec 06:41 UTC) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Diff against `main` | 1 file changed, 15 insertions(+), 7 deletions(-) |
| Branch and base | `fix/pacat-cmd-flood-coalesce` on the fork, base `main` |
| Title | changes to `pulse: avoid abort and leak on cork commands [bug:mid]` (title.txt) |
| Body | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/PR-200/body.md` |
| Commit messages | `PR-200/commit-msg-93966b43.txt`, `PR-200/commit-msg-eb8b39e4.txt` |

## Steps

1. Re-read the PR. Expected: open, head `91b48a02`, no review, no comment (snapshot of 16 Dec 06:16 UTC). If anybody has written since, stop: their request comes first and goes back to a lane.
2. Fetch the bundle into a clone of the fork (`git fetch <bundle> fix/pacat-cmd-flood-coalesce`), check out `FETCH_HEAD`, and compare `git rev-parse 'HEAD^{tree}'` with the tree above and every commit's author and committer with the identity above.
3. Sign every commit (`git rebase --exec 'git commit --amend --no-edit -S' 4d8c2519`); the tree must not change, and each message must equal its `commit-msg-*.txt` with no `Co-authored-by` line.
4. `git push --force-with-lease=fix/pacat-cmd-flood-coalesce:91b48a02a2d0c0a47007382fb83bb1f895e35afb <fork> HEAD:fix/pacat-cmd-flood-coalesce` (force-push: the PR's commits are replaced and nobody has reviewed them).
5. Publish `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/proof-for-publish/QubesOS__qubes-gui-daemon__200-revision/` as `proofs/QubesOS__qubes-gui-daemon__200-revision/` and put the permalink of its README.md where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-gui-daemon__200-revision/README.md.
6. Replace the body with `PR-200/body.md` and the title with `PR-200/title.txt`. No comment: nobody asked anything.
