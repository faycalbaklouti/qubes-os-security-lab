# Push instructions for QubesOS/qubes-core-admin-client#546

Written 16 Dec 2026 by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-client. For the judge: the lane has no credentials and pushed nothing.

## What goes out

Two commits replace the PR's only commit: the fix, then its test, in a separate commit (rule of 15 Dec). The check stays in `extract_rpm()` and now also refuses a package when a directory in it can't be listed. The posted check missed that case as the dom0 user, both live and in the unit test as `gitlab-runner`. The branch is rebased on current `main`, and the commit messages are new (no `Co-authored-by` trailer). The title changes, and the body is replaced (body.md).

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/546 |
| Head branch | `qvm-template-regular-files` in `faycalbaklouti/qubes-core-admin-client` |
| Head on GitHub when read | 1657a8a416281ac38c38d1b0cb4538c6babc99b5 (snapshot 2026-12-16T03:03:15Z) |
| Bundle | `qubes-core-admin-client-546.bundle`, sha256 f77551a4ee8ab9622062fb145f5369fef76fe9f09f68c7ab551a12688c1b87c6 |
| Ref in the bundle | `refs/heads/qvm-template-regular-files` = 539765f46e5d6cec7882d915e0ae9b2bf9339b71 (unsigned) |
| Commits | b81ae05 `qvm-template: allow only regular files and directories`, 539765f `tests: check which files qvm-template accepts in a package` |
| Prerequisite | e0746d6fe3540e4f0e8d62556d931290aa7f1511 (upstream `main` when the lane ran) |
| Tree the shape review judged | d3341bcf38f82820eb67777a83865f92e9948d75 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `qvm-template: allow only regular files and directories [sec:low]` (title.txt) |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since the snapshot, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin-client` that has upstream `main`:

   ```
   sha256sum qubes-core-admin-client-546.bundle
   git bundle verify qubes-core-admin-client-546.bundle
   git fetch qubes-core-admin-client-546.bundle refs/heads/qvm-template-regular-files
   git checkout -B qvm-template-regular-files FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print d3341bcf38f82820eb67777a83865f92e9948d75
   git log --format='%an <%ae>%n%cn <%ce>%n%B' origin/main..HEAD
   ```

3. Sign both commits without changing them, keeping author dates (`git rebase --exec 'git commit --amend --no-edit -S' origin/main` with key C639016166787AC6). Then check the tree again: it must still be d3341bcf38f82820eb67777a83865f92e9948d75.
4. Push once:

   ```
   git push --force-with-lease=qvm-template-regular-files:1657a8a416281ac38c38d1b0cb4538c6babc99b5 origin HEAD:qvm-template-regular-files
   ```

5. Publish `proof-for-publish/QubesOS__qubes-core-admin-client__546-r3/` from the lane dir, and put the permalink of its README where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-admin-client__546-r3/README.md.
6. Set the title from title.txt and replace the body with body.md. No reply is owed to anyone.

## Checks already done on this tree

- `style-check --kind shape --git <checkout> --base origin/main`: 0 failures, 0 warnings (tree d3341bcf).
- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin-client` on both messages: 0 failures, 0 warnings.
- Council: `COUNCIL/RESUBMIT-V3-core-admin-client-PR-546/` (plan round 1 clean, patch round 2 blocking with answers, patch round 3 clean) and `COUNCIL/RESUBMIT-V3-core-admin-client-PR-546-shape/round-1` (shape, `ship`, tree d3341bcf). Body and title: `COUNCIL/RESUBMIT-V3-core-admin-client-PR-546-prose/round-1` (cut-only round and reader test, clean); body.md and title.txt are its cut texts byte for byte.
- CI's pylint and test jobs, the unit arms and the live run on Qubes OS 4.3.2 are on the proof page. The fix commit cherry-picks onto `release4.3` without conflict (that build is the RPM the live run installed).
