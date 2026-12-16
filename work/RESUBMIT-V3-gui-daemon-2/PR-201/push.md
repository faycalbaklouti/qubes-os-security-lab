# Push notes for the judge: QubesOS/qubes-gui-daemon#201, revision of 16 Dec 2026

Kind `[bug:mid]`, no security claim. Rework of an already submitted PR, not paced (user, 16 Dec: "we want all already submitted brought to the same standard, no pacing on that").

## What is pushed

2 commit(s) that replace the PR's head `deb2196a9b7acc65a1bc32ed3274e8e094440f5d` (18 insertions and 16 deletions on 4d8c2519).

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/PR-201/qubes-gui-daemon-201.bundle`, ref `refs/heads/guid-xfce4-screensaver`, sha256 `17eac04e4b741abe5bdd52aa3e92da78baab9924ceb9888de5aa3a21f41dfde6`; it needs `4d8c2519ec70` |
| Head commit (unsigned) | `3dfd414a094ebfc3dd445b703c557067890d0084` |
| Tree, as reviewed in the shape round | `ad887d7d2464b44082eb40e3e6312a4f45a7b07f` |
| Parent of the first commit | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`, unchanged on 16 Dec 06:41 UTC) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Diff against `main` | 1 file changed, 18 insertions(+), 16 deletions(-) |
| Branch and base | `guid-xfce4-screensaver` on the fork, base `main` |
| Title | changes to `Keep qube popups below the xfce4-screensaver lock screen [bug:mid]` (title.txt) |
| Body | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/PR-201/body.md` |
| Commit messages | `PR-201/commit-msg-3dfd414a.txt`, `PR-201/commit-msg-54984bbb.txt` |

## Steps

1. Re-read the PR. Expected: open, head `deb2196a`, no review, no comment (snapshot of 16 Dec 06:16 UTC). If anybody has written since, stop: their request comes first and goes back to a lane.
2. Fetch the bundle into a clone of the fork (`git fetch <bundle> guid-xfce4-screensaver`), check out `FETCH_HEAD`, and compare `git rev-parse 'HEAD^{tree}'` with the tree above and every commit's author and committer with the identity above.
3. Sign every commit (`git rebase --exec 'git commit --amend --no-edit -S' 4d8c2519`); the tree must not change, and each message must equal its `commit-msg-*.txt` with no `Co-authored-by` line.
4. `git push --force-with-lease=guid-xfce4-screensaver:deb2196a9b7acc65a1bc32ed3274e8e094440f5d <fork> HEAD:guid-xfce4-screensaver` (force-push: the PR's commits are replaced and nobody has reviewed them).
5. Publish `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/proof-for-publish/QubesOS__qubes-gui-daemon__201-stacking/` as `proofs/QubesOS__qubes-gui-daemon__201-stacking/` and put the permalink of its README.md where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-gui-daemon__201-stacking/README.md.
6. Replace the body with `PR-201/body.md` and the title with `PR-201/title.txt`. No comment: nobody asked anything.
