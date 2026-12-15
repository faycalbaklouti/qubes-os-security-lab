# Push instructions for QubesOS/qubes-builderv2#274

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-CODE-builderv2). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit. The fix stays in `QubesExecutor.copy_out()` and shrinks: unpack into an empty directory inside the destination, keep the transfer only if it holds exactly the requested entry, report filesystem errors of that step as `ExecutorError`. Every change to the container executor, the symlink validator and the two mock-based tests are gone; two tests in the module's style run a real disposable instead.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-builderv2/pull/274 |
| Head branch | `fix/copy-out-staging` in `faycalbaklouti/qubes-builderv2` |
| Head on GitHub now | `dc43204f47f6e94535057a897007963252c76d66` (snapshot of 15 Dec 13:08 UTC) |
| Bundle | `qubes-builderv2-274.bundle`, sha256 BUNDLE_SHA256 |
| Ref in the bundle | `refs/heads/rcbv2/274` = HEAD_COMMIT (unsigned) |
| Parent | `12fc331b832e7384ceeba902a2af6978464857cc` (upstream `main`, checked live on 15 Dec; the bundle needs it as its prerequisite) |
| Tree that the shape review judged | TREE_HASH |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `qubes: copy out only the requested path [sec:mid]` |
| `git diff --shortstat 12fc331` | before: `3 files changed, 152 insertions(+), 32 deletions(-)`; after: SHORTSTAT |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since the 13:08 UTC snapshot, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-builderv2` that has upstream `main`:

   ```
   git bundle verify qubes-builderv2-274.bundle
   git fetch qubes-builderv2-274.bundle refs/heads/rcbv2/274
   git checkout -B fix/copy-out-staging FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print TREE_HASH
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6, author date kept), then check the tree again: it must still be TREE_HASH.
4. Push once:

   ```
   git push --force-with-lease=fix/copy-out-staging:dc43204f47f6e94535057a897007963252c76d66 origin HEAD:fix/copy-out-staging
   ```

5. Publish the proof folder `proof-for-publish/QubesOS__qubes-builderv2__copy-out-isolation-r2/` from the lane dir and put the permalink of its README where `FACTS.md` says `PROOF_URL`. Its harness has neutral dom0 paths and the README's role names for the qubes.
6. Set the title, and replace the body with the text the prose step writes from `FACTS.md` (written again from the fact list, not edited on top of the old body). No reply is owed to anyone: nobody has reviewed or commented except Codecov.

## Checks already done on this commit

CHECKS
