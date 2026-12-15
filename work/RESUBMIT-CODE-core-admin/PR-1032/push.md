# Push instructions for QubesOS/qubes-core-admin#1032

Written 14 Dec 2026 by Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit: the changed line of `qubes/ext/admin.py` is the same, the test is one tag instead of a loop over three, and the commit message is new (no prefix, a bare issue line instead of `Fixes`, no `Co-authored-by` trailer).

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1032 |
| Head branch | `fix/protect-backup-restore-tags` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub now | 7b820853b6ca84bfd2667c3b28c3c27196770a41 (read 14 Dec 19:03 UTC) |
| Bundle | `qubes-core-admin-1032.bundle`, sha256 9cbcafa61baa36999060fde11f7d2fb012da33a57a17776c29fc183c5c6ace7b |
| Ref in the bundle | `refs/heads/rcca/1032` = db5f38c6dc5c3299f754ad155b752bc568c07217 (unsigned) |
| Parent | 54618967645f712a6cab3f412b29584d8a2a75d1 (upstream `main` when the lane started; `main` is now a9419362, and the commit merges into it without conflict) |
| Tree that the shape review judged | a9842ffcd18a276c3b8606cc6e85fb6a8835e157 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Let only dom0 change backup-restore-* tags [sec:low]` |

QubesOS/qubes-issues#11358 carries `[bug:mid]` in its title and this PR `[sec:low]`. An issue and its fix PRs share one tag, so one of the two has to be set again by the priority judge.

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since 19:03 UTC, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1032.bundle
   git fetch qubes-core-admin-1032.bundle refs/heads/rcca/1032
   git checkout -B fix/protect-backup-restore-tags FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print a9842ffcd18a276c3b8606cc6e85fb6a8835e157
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6, author date kept), then check the tree again: it must still be a9842ffcd18a276c3b8606cc6e85fb6a8835e157.
4. Push once:

   ```
   git push --force-with-lease=fix/protect-backup-restore-tags:7b820853b6ca84bfd2667c3b28c3c27196770a41 origin HEAD:fix/protect-backup-restore-tags
   ```

5. Publish the proof folder `proof-for-publish/QubesOS__qubes-core-admin__1032-r2/` from the lane dir and put the permalink of its README where `FACTS.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/README.md`. The folder is already sanitized (see its last paragraph); the raw logs are in `PR-1032/live-raw/`.
6. Set the title, and replace the body with the text the prose step writes from `FACTS.md` (written again from the fact list, not edited on top of the old body). No reply is owed to anyone.

## Checks already done on this commit

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin`: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape`: 0 failures, 0 warnings, no warning (`style-shape.txt`).
- `style-check --kind issue` on the proof README: 0 failures; its warnings are about sentences that name the commit, the package and the repository, and about the fixed-form models line.
- Council: the last round, a shape round on this tree, is clean (`COUNCIL/RESUBMIT-CODE-core-admin-1032/`, shape round 4).
- The commit merges into `main` a9419362 without conflict and its test modules pass on the merged tree (`merge-check/`). It is not rebased.
