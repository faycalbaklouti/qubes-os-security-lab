# Push notes for the judge: QubesOS/qubes-gui-daemon#191, revision of 16 Dec 2026

Kind `[bug:low]`, no security claim. Rework of an already submitted PR, not paced (user, 16 Dec: "we want all already submitted brought to the same standard, no pacing on that").

## What is pushed

1 commit(s) that replace the PR's head `c61820dec99913b896dd7e4c9efa5360d0129277` (22 insertions and 24 deletions on 9d1dc964 (older merge base)).

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/PR-191/qubes-gui-daemon-191.bundle`, ref `refs/heads/fix/cmdline-prop-cardinal`, sha256 `7e8c111820b60cc377b51476f6459ac2a562a8b30d2d0fa982b868373efb15f4`; it needs `4d8c2519ec70` |
| Head commit (unsigned) | `29b5a2e8da07acf85c478e8cf2b9cf673768b7a2` |
| Tree, as reviewed in the shape round | `4e9650aa4770fa462ebe3ca1119480165ae83de9` |
| Parent of the first commit | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`, unchanged on 16 Dec 06:41 UTC) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Diff against `main` | 1 file changed, 1 insertion(+), 1 deletion(-) |
| Branch and base | `fix/cmdline-prop-cardinal` on the fork, base `main` |
| Title | changes to `xside: allocate sizeof(long) per -p cardinal value [bug:low]` (title.txt) |
| Body | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/PR-191/body.md` |
| Commit messages | `PR-191/commit-msg-29b5a2e8.txt` |

## Steps

1. Re-read the PR. Expected: open, head `c61820de`, no review, no comment (snapshot of 16 Dec 06:16 UTC). If anybody has written since, stop: their request comes first and goes back to a lane.
2. Fetch the bundle into a clone of the fork (`git fetch <bundle> fix/cmdline-prop-cardinal`), check out `FETCH_HEAD`, and compare `git rev-parse 'HEAD^{tree}'` with the tree above and every commit's author and committer with the identity above.
3. Sign every commit (`git rebase --exec 'git commit --amend --no-edit -S' 4d8c2519`); the tree must not change, and each message must equal its `commit-msg-*.txt` with no `Co-authored-by` line.
4. `git push --force-with-lease=fix/cmdline-prop-cardinal:c61820dec99913b896dd7e4c9efa5360d0129277 <fork> HEAD:fix/cmdline-prop-cardinal` (force-push: the PR's commits are replaced and nobody has reviewed them).
5. Publish `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/proof-for-publish/QubesOS__qubes-gui-daemon__191-revision/` as `proofs/QubesOS__qubes-gui-daemon__191-revision/` and put the permalink of its README.md where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-gui-daemon__191-revision/README.md.
6. Replace the body with `PR-191/body.md` and the title with `PR-191/title.txt`. No comment: nobody asked anything.
