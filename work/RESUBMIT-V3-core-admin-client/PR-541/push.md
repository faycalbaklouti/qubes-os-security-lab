# Push instructions for QubesOS/qubes-core-admin-client#541

Written 16 Dec 2026 by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-client. For the judge: the lane has no credentials and pushed nothing.

## What goes out

Three commits replace the PR's only commit: a test that already passes on `main`, the fix, then the test that needs it (rule of 15 Dec). The fix is now one `elif` in the existing reconcile loop of `refresh_cache()`, instead of a second loop over the same objects. The branch is rebased on current `main`, the commit messages are new (no `app:` prefix, no `Co-authored-by` trailer), the title changes, and the body is replaced (body.md).

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/541 |
| Head branch | `power-state-from-vm-list` in `faycalbaklouti/qubes-core-admin-client` |
| Head on GitHub when read | 873d64a6ba3499640297913fd9977a3a45a88e28 (snapshot 2026-12-16T03:03:15Z) |
| Bundle | `qubes-core-admin-client-541.bundle`, sha256 264395e0e8c83ae57b9458a5828e1132021cc4b6f29e6b7d7ab7b46699e878c9 |
| Ref in the bundle | `refs/heads/power-state-from-vm-list` = 39e87cb717eb894c1bffce2001fcd422ffd32804 (unsigned) |
| Commits | 84517bc `tests: keep a power state set by an event across a refresh`, ed67ba4 `Fill empty power state caches from admin.vm.List`, 39e87cb `tests: fill power state of existing qubes from admin.vm.List` |
| Prerequisite | e0746d6fe3540e4f0e8d62556d931290aa7f1511 (upstream `main` when the lane ran) |
| Tree the shape review judged | c92aa706dd6e84cd215114b7b726b371d6523960 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Fill empty power state caches from admin.vm.List [perf:low]` (title.txt) |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since the snapshot, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin-client` that has upstream `main`:

   ```
   sha256sum qubes-core-admin-client-541.bundle
   git bundle verify qubes-core-admin-client-541.bundle
   git fetch qubes-core-admin-client-541.bundle refs/heads/power-state-from-vm-list
   git checkout -B power-state-from-vm-list FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print c92aa706dd6e84cd215114b7b726b371d6523960
   git log --format='%an <%ae>%n%cn <%ce>%n%B' origin/main..HEAD
   ```

3. Sign the three commits without changing them, keeping author dates (`git rebase --exec 'git commit --amend --no-edit -S' origin/main` with key C639016166787AC6). Then check the tree again: it must still be c92aa706dd6e84cd215114b7b726b371d6523960.
4. Push once:

   ```
   git push --force-with-lease=power-state-from-vm-list:873d64a6ba3499640297913fd9977a3a45a88e28 origin HEAD:power-state-from-vm-list
   ```

5. Publish `proof-for-publish/QubesOS__qubes-core-admin-client__541-r3/` from the lane dir, and put the permalink of its README where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-admin-client__541-r3/README.md.
6. Set the title from title.txt and replace the body with body.md. No reply is owed to anyone.

## Checks already done on this tree

- `style-check --kind shape --git <checkout> --base origin/main`: 0 failures, 0 warnings (tree c92aa706).
- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin-client` on all three messages: 0 failures, 0 warnings.
- Council: `COUNCIL/RESUBMIT-V3-core-admin-client-PR-541/` (plan round 1 blocking with answers, patch rounds 2 and 3 clean) and `COUNCIL/RESUBMIT-V3-core-admin-client-PR-541-shape/round-1` (shape, `ship`, tree c92aa706). Body and title: `COUNCIL/RESUBMIT-V3-core-admin-client-PR-541-prose/round-1` (cut-only round and reader test, clean); body.md and title.txt are its cut texts byte for byte.
- CI's pylint and test jobs on every commit, the unit arms and the live run on bare-metal Qubes OS 4.3.2 are on the proof page.
