# Push instructions: QubesOS/qubes-gui-daemon#199 (pr-revision), 16 Dec 2026

Not a security item: `[bug:low]`. The change keeps qube windows working on an X server without access to `/dev/xen/privcmd`. It makes no permission tighter and shows no boundary crossing.

| | |
|---|---|
| Bundle | `PR-199/qubes-gui-daemon-199.bundle`, ref `refs/heads/fix/shmoverride-optional-privcmd-9717` (the PR's head branch), range `4d8c2519..` |
| Commit (unsigned) | `c7ffe6dabef357deacb2e8c7f51cbba9716e4148` |
| Tree (shape round 3 said ship) | `245befb58f4fb415eacfd8cf6a711fba9ff1785a` |
| Parent | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`, unchanged since 5 Dec) |
| Replaces | the PR's only commit `5d74d55e743fe842b1b93adeb00b59825e56675d` |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | `shmoverride/shmoverride.c`, 11 insertions, 2 deletions (PR head: 3 files, 247 insertions, 7 deletions) |
| Commit message | `PR-199/commit-msg.txt`, `style-check --kind commit-msg`: 0 failures, 0 warnings |
| Written by | Claude Opus 5.5, lane RESUBMIT-V3-gui-daemon-3 (transcript /srv/lanes/RESUBMIT-V3-gui-daemon-3/out.jsonl on aws2) |

## Steps

1. Re-read the PR: expected open, head `5d74d55e`, no comment and no review by a person. If anything is new, stop and send it back to this lane.
2. `git fetch PR-199/qubes-gui-daemon-199.bundle fix/shmoverride-optional-privcmd-9717`, check out `FETCH_HEAD`, and compare `git rev-parse 'HEAD^{tree}'` and the author and committer with the table.
3. Sign it (`git commit --amend --no-edit -S`). The tree must not change, and the message must equal `commit-msg.txt`, with no `Co-authored-by` or `Signed-off-by`.
4. `git push --force-with-lease=fix/shmoverride-optional-privcmd-9717:5d74d55e743fe842b1b93adeb00b59825e56675d <fork> HEAD:fix/shmoverride-optional-privcmd-9717`.
5. Publish `proof-for-publish/QubesOS__qubes-gui-daemon__199-revision/` as `proofs/QubesOS__qubes-gui-daemon__199-revision/` (PNGs through Git LFS). The body's `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-gui-daemon__199-revision/README.md` and the `13f990f7e995180d201cd90452e46255da708eeb` in its two image URLs are replaced by the publisher.
6. Replace the PR body with `PR-199/body.md` in one edit. The title becomes `shmoverride: keep mapping grant refs without privcmd [bug:low]` (`title.txt`).
7. No comment: nobody asked for anything.
