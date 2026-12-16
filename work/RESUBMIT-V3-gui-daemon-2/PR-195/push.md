# Push notes for the judge: QubesOS/qubes-gui-daemon#195, revision of 16 Dec 2026

Kind `[bug:low]`, no security claim. Rework of an already submitted PR, not paced (user, 16 Dec: "we want all already submitted brought to the same standard, no pacing on that").

## What is pushed

1 commit(s) that replace the PR's head `987b810bc7aa8b7aa70926595a5ee96979b6880c` (13 insertions and 6 deletions on 4d8c2519).

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/PR-195/qubes-gui-daemon-195.bundle`, ref `refs/heads/fix/selinux-optional-qubes-var-run`, sha256 `b17e645618fd76c9f61e4f339ac9fb3a8dbb337ac0c9f0236b8c426354d3a483`; it needs `4d8c2519ec70` |
| Head commit (unsigned) | `98e11393649df00f48ce73438668ac448830faec` |
| Tree, as reviewed in the shape round | `6b441e872bebee568b240fe0330a9d90d1b922a2` |
| Parent of the first commit | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`, unchanged on 16 Dec 06:41 UTC) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Diff against `main` | 1 file changed, 12 insertions(+), 6 deletions(-) |
| Branch and base | `fix/selinux-optional-qubes-var-run` on the fork, base `main` |
| Title | unchanged |
| Body | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/PR-195/body.md` |
| Commit messages | `PR-195/commit-msg-98e11393.txt` |

## Steps

1. Re-read the PR. Expected: open, head `987b810b`, no review, no comment (snapshot of 16 Dec 06:16 UTC). If anybody has written since, stop: their request comes first and goes back to a lane.
2. Fetch the bundle into a clone of the fork (`git fetch <bundle> fix/selinux-optional-qubes-var-run`), check out `FETCH_HEAD`, and compare `git rev-parse 'HEAD^{tree}'` with the tree above and every commit's author and committer with the identity above.
3. Sign every commit (`git rebase --exec 'git commit --amend --no-edit -S' 4d8c2519`); the tree must not change, and each message must equal its `commit-msg-*.txt` with no `Co-authored-by` line.
4. `git push --force-with-lease=fix/selinux-optional-qubes-var-run:987b810bc7aa8b7aa70926595a5ee96979b6880c <fork> HEAD:fix/selinux-optional-qubes-var-run` (force-push: the PR's commits are replaced and nobody has reviewed them).
5. Publish `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/proof-for-publish/QubesOS__qubes-gui-daemon__195-revision/` as `proofs/QubesOS__qubes-gui-daemon__195-revision/` and put the permalink of its README.md where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-gui-daemon__195-revision/README.md.
6. Replace the body with `PR-195/body.md`. No comment: nobody asked anything.
