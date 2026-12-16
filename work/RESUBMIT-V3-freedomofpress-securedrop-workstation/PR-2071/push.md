# Push instructions for freedomofpress/securedrop-workstation#2071

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-freedomofpress-securedrop-workstation; Fable unavailable, see family.note). The lane has no credentials and pushed nothing.

The tree doesn't change. The PR's one commit becomes two: the fix, then its tests (user rule of 15 Dec). The body is replaced. The title stays. There's no reply: nobody asked for this change, and our answer to deeplow's review is already posted.

| | |
|---|---|
| PR | https://github.com/freedomofpress/securedrop-workstation/pull/2071 |
| Head branch | `fix/usb-mount-path-with-spaces` in `faycalbaklouti/securedrop-workstation` |
| Head on GitHub now | 73e75e307195e068467e71f466964c908e0cb00d (API read 16 Dec, 07:14 UTC) |
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-freedomofpress-securedrop-workstation/PR-2071/securedrop-workstation-2071.bundle`, sha256 8da43276f5cf16455a43870642a8b3e10d8332a965af8351fd45bcedb731a67c |
| Ref in the bundle | `refs/heads/fix/usb-mount-path-with-spaces` = ad9a2c550d84e15f1ef5db5b338d344e496e5d7b (unsigned) |
| Commits | e91eca8ef33725586ceab00951240d628caa218e "Accept USB paths with spaces in submission key export" (fix, Fixes #2070); ad9a2c550d84e15f1ef5db5b338d344e496e5d7b "Add tests for the USB export folder checks" |
| Parent | b7f8edbd553f5f133546ec22c94fc290dfacb87e (the PR's base, unchanged) |
| Tree (shape round 2, ship) | a5cf1f564d0ad6edf29944f74209f4f3981983dc, the same as the current head 73e75e3 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; no trailers |
| Body | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-freedomofpress-securedrop-workstation/PR-2071/body.md` (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/freedomofpress__securedrop-workstation__2071-split/README.md is the permalink of proof-for-publish/freedomofpress__securedrop-workstation__2071-split/README.md) |
| `git diff --shortstat` vs b7f8edbd | before (73e75e3) and after (ad9a2c5): 2 files changed, 51 insertions(+), 4 deletions(-) |

## Steps
1. Read the PR again. If anyone has commented or reviewed since our reply of 16 Dec 01:32 UTC, stop and follow their word.
2. `git bundle verify`, `git fetch <bundle> refs/heads/fix/usb-mount-path-with-spaces`, `git checkout -B fix/usb-mount-path-with-spaces FETCH_HEAD`, check that `git rev-parse HEAD^{tree}` prints a5cf1f564d0ad6edf29944f74209f4f3981983dc.
3. Sign both commits without changing them (`git rebase --exec 'git commit --amend --no-edit -S' b7f8edbd553f`) and check the tree again.
4. `git push --force-with-lease=fix/usb-mount-path-with-spaces:73e75e307195e068467e71f466964c908e0cb00d origin HEAD:fix/usb-mount-path-with-spaces`
5. Publish the proof folder, put its permalink where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/freedomofpress__securedrop-workstation__2071-split/README.md, and replace the body.

## Checks done on this tree
- make lint exit 0 and make test-local pass on each commit in quay.io/fedora/fedora:41 (290 and 293 passed, 238 skipped).
- style-check: commit-msg 0/0 on both, shape 0 failures (2 same-stmt WARN: deeplow's two errors), pr-body 0 failures.
- Council: plan round 1 (answered), shape round 2 ship, prose round 1 clean.
