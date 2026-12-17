# Push instructions for QubesOS/qubes-core-admin-client#541 (rebase onto main after #445)

Written 17 Dec 2026 by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-client. For the judge: the lane has no credentials and pushed nothing. The 16 Dec instructions are push.md.20261216 (applied by the judge at 08:16 UTC, done record JUDGE-QUEUE/done/RESUBMIT-V3-core-admin-client-PR-541.md).

## What goes out

Upstream merged #445 (`refactor VMCollection`) into `main` on 17 Dec 02:27 UTC, and #541 now conflicts with `main`. #445 doesn't do what #541 does: after a reconnect, `main` still fills the listed power state only into objects it creates. The three commits are rebased onto `main` 5045a7b with the same design: the fix is one `elif` at the end of #445's reconciliation loop in `refresh_cache()`, and the two tests move after #445's tests as test_019 and test_020. Commit messages and title stay as they are. The body is replaced (body.md): its caching-off sentence now names `get_power_state()`, the #445 sentence is gone, and the fold has the 17 Dec counts.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/541 |
| Head branch | `power-state-from-vm-list` in `faycalbaklouti/qubes-core-admin-client` |
| Head on GitHub when read | 3e3dbeb09abb9c84e2a06531c6de996493679187 (anonymous API, 17 Dec 03:1x UTC: open, `mergeable_state: dirty`, 2 comments, 0 reviews) |
| Bundle | `qubes-core-admin-client-541-r4.bundle`, sha256 dba995712c0e1f54b972c169ee7ffdb937ccef7f0900787f9cbd243e14f2168f |
| Ref in the bundle | `refs/heads/power-state-from-vm-list` = 6ae22af73fd469793a8a04966d50c2991d8ebedb (unsigned) |
| Commits | 711a7df `tests: keep a power state set by an event across a refresh`, 456f758 `Fill empty power state caches from admin.vm.List`, 6ae22af `tests: fill power state of existing qubes from admin.vm.List` |
| Prerequisite | 5045a7bb0ea811a5b9f75b17c20086b26b2992ae (upstream `main`, merge of #445) |
| Tree the shape review judged | 63b99eb1cc0b9277092e34c03a778c45aaed54f1 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | unchanged: `Fill empty power state caches from admin.vm.List [perf:low]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since 17 Dec 03:1x UTC, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin-client` that has upstream `main` at 5045a7b:

   ```
   sha256sum qubes-core-admin-client-541-r4.bundle
   git bundle verify qubes-core-admin-client-541-r4.bundle
   git fetch qubes-core-admin-client-541-r4.bundle refs/heads/power-state-from-vm-list
   git checkout -B power-state-from-vm-list FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print 63b99eb1cc0b9277092e34c03a778c45aaed54f1
   git log --format='%an <%ae>%n%cn <%ce>%n%B' origin/main..HEAD
   ```

3. Sign the three commits without changing them, keeping author dates (`git rebase --exec 'git commit --amend --no-edit -S' origin/main` with key C639016166787AC6). Then check the tree again: it must still be 63b99eb1cc0b9277092e34c03a778c45aaed54f1.
4. Push once:

   ```
   git push --force-with-lease=power-state-from-vm-list:3e3dbeb09abb9c84e2a06531c6de996493679187 origin HEAD:power-state-from-vm-list
   ```

5. Publish `proof-for-publish/QubesOS__qubes-core-admin-client__541-r4/` from the lane dir, and put the permalink of its README where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9c30e634e8fba918a09432eee158e19550761ed/proofs/QubesOS__qubes-core-admin-client__541-r4/README.md.
6. Replace the body with body.md. The title doesn't change. No reply is owed to anyone: the only maintainer word on the PR is marmarek's `PipelineRetry` of 15 Dec.

## Checks already done on this tree

- `style-check --kind shape --git <checkout> --base origin/main`: 0 failures, 0 warnings (tree 63b99eb1, 4 changed non-test lines).
- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin-client` on all three messages: 0 failures, 0 warnings.
- `git diff --shortstat` against the base: 2 files changed, 40 insertions, before (3e3dbeb on e0746d6) and after (6ae22af on 5045a7b) the rebase.
- Council: `COUNCIL/RESUBMIT-V3-core-admin-client-PR-541-shape/round-2` (shape on tree 63b99eb1, GPT 6.3 Astra, `ship`, RESPONSES.md and TREE.txt). Body: `COUNCIL/RESUBMIT-V3-core-admin-client-PR-541-prose/round-2` and `round-3` (cut-only rounds with reader tests, GPT 6.3 Astra, clean); body.md is round 3's cut text byte for byte.
- CI's pylint and test jobs on `main` and on every commit, the unit arms and the live run on bare-metal Qubes OS 4.3.2 are on the proof page.
