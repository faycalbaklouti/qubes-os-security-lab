# Push instructions for arkenoi/qubes-win-idd-driver#11

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-arkenoi-qubes-win-idd-driver, the PR's code author for this
revision). For the judge; the lane has no credentials and pushed nothing.

## What goes out

Two commits that replace the PR's one commit (`66b6a872`). Gemini 4 Neon wrote that commit, so every changed line was
written again here. The first commit scopes the management qube's tag rules in both testbed policies, and the second
drops the title fallback of `local.WinWindowShot`. Reasons are in DECISION.md and PLAN.md.

| | |
|---|---|
| PR | https://github.com/arkenoi/qubes-win-idd-driver/pull/11 |
| Head branch | `fix/testbed-tag-policy-and-windowshot-dom0` in `faycalbaklouti/qubes-win-idd-driver` (the name stays) |
| Head on GitHub now | `66b6a8721fa47d87cd0ecb5e0ca4eb324a0e1b6e` (snapshot of 16 Dec 03:03 UTC and the anonymous API at 04:2x UTC); no comments or reviews |
| Bundle | `qubes-win-idd-driver-11.bundle`, sha256 `151e18c6a288c7ae3e93497ae01ee4738273abaac4142be2fd5869f37953b6ef` |
| Ref in the bundle | `refs/heads/rv3idd/11` = `86360ad27b45e38b263c158afebabb8565f390bf` (unsigned); commits `cd78dfa9`, `86360ad2` |
| Parent | `8f8725a583cc19636a9bf73dbb801a624af2e2f0` (upstream `main` at 03:23 UTC, a prerequisite of the bundle). Upstream `main` was 5 commits further at 04:4x UTC (`7d5ef69a`); none of them touches the three files, and the branch merges cleanly with it. |
| Tree the shape review judged | `378c69163daf419565f80035d44542234a970b2f` (council round 3, verdict ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Title | new, from `PR-11/title.txt`: `testbed: scope the management qube's tag rules and drop window title matching [sec:low]` (the live title, `testbed: scope tag.Set policy and drop dom0 window fallback [sec:low]`, was Gemini 4 Neon's and named only tag.Set) |
| Diff against `main` | old head `3 files changed, 23 insertions(+), 38 deletions(-)`; this revision `3 files changed, 18 insertions(+), 39 deletions(-)` |

## Steps

1. Read the PR and issue #10 again (body, comments, reviews, head). If anyone has commented or reviewed since 16 Dec
   04:20 UTC, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-win-idd-driver` with upstream `main` fetched (the bundle needs `8f8725a5`):

   ```
   git bundle verify qubes-win-idd-driver-11.bundle
   git fetch qubes-win-idd-driver-11.bundle refs/heads/rv3idd/11
   git checkout -B fix/testbed-tag-policy-and-windowshot-dom0 FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print 378c69163daf419565f80035d44542234a970b2f
   git log --format='%an <%ae>%n%cn <%ce>%n%B' 8f8725a5..HEAD
   ```

3. Sign both commits without changing them (key C639016166787AC6, author dates kept), then check the tree again: it
   must still be `378c69163daf419565f80035d44542234a970b2f`.
4. Push once:

   ```
   git push --force-with-lease=fix/testbed-tag-policy-and-windowshot-dom0:66b6a8721fa47d87cd0ecb5e0ca4eb324a0e1b6e origin HEAD:fix/testbed-tag-policy-and-windowshot-dom0
   ```

5. Publish the proof folder `proof-for-publish/arkenoi__qubes-win-idd-driver__11-r2/` from the lane dir, and put the
   permalink of its README where `body.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4a8990dca651d62e004dbf09b05670b4cde2ffef/proofs/arkenoi__qubes-win-idd-driver__11-r2/README.md`.
6. Replace the PR body with `body.md` (written again from FACTS.md, not edited on top of the old body). No reply is
   owed to anyone.
7. Issue #10: its queued edit (`RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10`, held on 16 Dec 03:56 UTC) still
   describes the old head. Its sentence "The management qube can then set only the `win-idd-testbed` tag, and only on
   qubes it created" and the head `66b6a872` in its fold no longer match this branch. That lane should update both
   and link the new proof page before the issue edit goes out.

## Checks already done on this branch

- `style-check --kind commit-msg` on both commits: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape`: 0 failures, 1 warning, `size` (53 changed non-test lines; 39 of the 57 changed lines are
  deletions, and NOTES.md has the reason) (`style-shape.txt`).
- `bash -n` on both scripts, at each commit.
- CI's offline suites (`tools/tests/run-offline-suites.sh`) on `main`, `cd78dfa9` and `86360ad2`: the same 100 pass
  and the same 4 fail on all three (the 4 need `pwsh`, which the test machine lacks).
- Council: plan (round 1, GPT 6.3 Astra), patch (round 2, Gemini 4 Neon after GPT 6.3 Astra failed), shape (round 3,
  GPT 6.3 Astra, ship). Every point is answered in `COUNCIL/RESUBMIT-V3-arkenoi-qubes-win-idd-driver-PR-11/round-*/RESPONSES.md`.
- End to end on bare-metal Qubes OS 4.3.2: `main`, this tree, and this tree with both commits reverted (proof folder).
- A simulated apply: a fresh repository with upstream `main` at depth 50 verifies the bundle, fetches its head, and
  gets tree `378c6916` and merge base `8f8725a5`.
