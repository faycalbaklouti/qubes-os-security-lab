# Push instructions for QubesOS/qubes-core-admin-client#546

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-CODE-core-admin-client; the writer gate's choice while Fable 5.2 is constrained). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit. The check stays where it was, in `extract_rpm()`, and now also refuses a package when a directory in it can't be listed. The test runs once per template directory mode and asserts refusal before `truncate`. The commit message is new (subject 60 characters, no `Co-authored-by` trailer), and the commit is rebased on current `main`.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/546 |
| Head branch | `qvm-template-regular-files` in `faycalbaklouti/qubes-core-admin-client` |
| Head on GitHub when read | 1657a8a416281ac38c38d1b0cb4538c6babc99b5 (snapshot 15 Dec 13:08 UTC) |
| Bundle | `qubes-core-admin-client-546.bundle`, sha256 BUNDLE_SHA256 |
| Ref in the bundle | `refs/heads/rcac/546` = HEAD_COMMIT (unsigned) |
| Parent | e0746d6fe3540e4f0e8d62556d931290aa7f1511 (upstream `main` when the lane ran) |
| Tree the shape review judged | TREE_HASH |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `qvm-template: accept only regular files in template packages [sec:low]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since the snapshot, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin-client` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-client-546.bundle
   git fetch qubes-core-admin-client-546.bundle refs/heads/rcac/546
   git checkout -B qvm-template-regular-files FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print TREE_HASH
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6, author date kept), then check the tree again: it must still be TREE_HASH.
4. Push once:

   ```
   git push --force-with-lease=qvm-template-regular-files:1657a8a416281ac38c38d1b0cb4538c6babc99b5 origin HEAD:qvm-template-regular-files
   ```

5. Publish the proof folder `proof-for-publish/QubesOS__qubes-core-admin-client__546-r2/` from the lane dir and put the permalink of its README where `FACTS.md` says PROOF_URL. The folder has no host names or IP addresses (checked with a grep before it was copied).
6. Set the title, and replace the body with the text the prose step writes from `FACTS.md`, written again from the fact list, not edited on top of the old body. No reply is owed to anyone.

## Checks already done on this commit

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin-client`: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape`: 0 failures, 0 warnings (`style-shape.txt`).
- `style-check --kind issue` on the proof README: 0 failures, 0 warnings.
- Council: see `COUNCIL/RESUBMIT-CODE-core-admin-client-546/`; the last round is a shape round on TREE_HASH.
- The same change cherry-picks onto `release4.3` without conflict (7504e49 in the lane's build), and that build is the one the live run installed as an RPM.
