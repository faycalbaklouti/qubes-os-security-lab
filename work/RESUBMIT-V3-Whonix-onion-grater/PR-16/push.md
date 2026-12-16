# Push instructions for Whonix/onion-grater#16

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-Whonix-onion-grater, the PR's code author for this revision). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's two commits (`9a658c5`, `aecec285`). It keeps only the security fix, the `HS_DESC` filter, and puts its state in the session object. The regex, `DEL_ONION`/`onions/current`, `DisableNetwork`, filter-matching and merger changes of the old head are gone (reasons in DECISION.md, notes in TRACKER-NOTES.md).

| | |
|---|---|
| PR | https://github.com/Whonix/onion-grater/pull/16 |
| Head branch | `fix/regex-anchor-isolation-and-merger` in `faycalbaklouti/onion-grater` (the name stays; GitHub ties the PR to it) |
| Head on GitHub now | `aecec285eff460ff3c7ee934ba6c7378755ced05` (snapshot of 15 Dec 23:51 UTC and `git ls-remote` at 16 Dec 00:50 UTC: `refs/pull/16/head`) |
| Bundle | `onion-grater-16.bundle`, sha256 `5a5891b8977407cbd306577229df54833751d2f5815977b498bf994440167396` |
| Ref in the bundle | `refs/heads/rv3og/16` = `e86e28f2e0a1447fba7b6989ac01d1f298ca54ad` (unsigned) |
| Parent | `347c8f0af8c7481c0ef534007ad7fddfabdb4491` (upstream `master`, unchanged since the PR was opened) |
| Tree that the shape review judged | `763c7a60a4ba1e923e64b416f178d08ffd7ba61d` (council round 3, verdict ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Restrict HS_DESC events to the client's onions and lookups [sec:mid]` |
| Diff against `master` | old head: `3 files changed, 345 insertions(+), 112 deletions(-)`; this revision: `1 file changed, 84 insertions(+)` |

## Steps

1. Read the PR and issue #15 again (body, comments, reviews, head). If anyone has commented or reviewed since 15 Dec 23:51 UTC, stop and follow their word.
2. In a clone of `faycalbaklouti/onion-grater` that has upstream `master`:

   ```
   git bundle verify onion-grater-16.bundle
   git fetch onion-grater-16.bundle refs/heads/rv3og/16
   git checkout -B fix/regex-anchor-isolation-and-merger FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print 763c7a60a4ba1e923e64b416f178d08ffd7ba61d
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6, author date kept), then check the tree again: it must still be `763c7a60a4ba1e923e64b416f178d08ffd7ba61d`. The PR's earlier commits were signed the same way.
4. Push once:

   ```
   git push --force-with-lease=fix/regex-anchor-isolation-and-merger:aecec285eff460ff3c7ee934ba6c7378755ced05 origin HEAD:fix/regex-anchor-isolation-and-merger
   ```

5. Publish the proof folder `proof-for-publish/Whonix__onion-grater__16-r2/` from the lane dir and put the permalink of its README where `body.md` and the issue text say `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ba1947ff4d4f24f70c10b662f8165ee5fb5c7467/proofs/Whonix__onion-grater__16-r2/README.md`.
6. Apply the issue-edit item for #15 (`RESUBMIT-V3-Whonix-onion-grater-ISSUE-15`) in the same session, so the PR's `Fixes #15` matches the issue.
7. Set the title and replace the PR body with `body.md` (written again from FACTS.md, not edited on top of the old body). No reply is owed to anyone.

## Checks already done on this commit

- `style-check --kind commit-msg --repo Whonix/onion-grater`: 0 failures, 1 warning (`S11 dash_semicolon` on the literal option `--complain`) (`style-commit-msg.txt`).
- `style-check --kind shape`: 0 failures, 2 warnings: `size` (84 changed lines, 46 of them code; no smaller change keeps Bisq 2, Haveno and OnionShare working) and `same-stmt` (`response_rewriter = _response_rewriter`, the file's way of chaining response rewriters; `master` writes it twice, each installs a different rewriter) (`style-shape.txt`).
- `ruff format --check usr/lib/onion-grater` clean (the file is ruff-formatted on `master`); `ruff check` gives the same findings on `master` and on the branch.
- Council: plan (round 1), patch (round 2) and shape (round 3, ship) by GPT 6.3 Astra; every point answered (`COUNCIL/RESUBMIT-V3-Whonix-onion-grater-PR-16/round-*/RESPONSES.md`).
- Tests: the repository's dist-ai suites as CI runs them, the harness in three arms, and two full end-to-end runs plus four debug-log runs on a real Whonix 18 gateway with two workstations (proof folder).
