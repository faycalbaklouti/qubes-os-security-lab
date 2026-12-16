# Round 1 (plan) responses, author Claude Opus 5.5

## BLOCKING

1. Commit 4 doesn't fix the crash; prefer C without it.
   Partly accepted (text), rejected (drop). The proof page says so itself: "With a negative QubesDB length the test unikernel still stops ... the change is that the error is a clear `Failure` raised at the length check rather than an `Invalid_argument` from `String.sub`." The body will describe commit 4 exactly that way and say the QubesDB failure stays fatal; FACTS.md no longer calls it a fix of a crash.
   Why keep it: (a) #83 item 1 is this defect, and #85, already posted, opens with "#84 fixes the parsing bugs from #83 and rejects negative body sizes in `Msg_chan.recv`. The remaining items of #83 are design choices". Dropping it would leave #83 item 1 with no home and make #85's first sentence false. (b) The check makes a malformed length fail the way `Msg_chan` already fails on a vchan read error (`>>!=` raises `Failure`), at the one place all three protocols read through, instead of an `Invalid_argument` from the stdlib; 3 lines. (c) #61 is about a different path (critic says so); the open question of closing vs raising is the #45 pattern, which #85 question 2 already asks for `start_connection`. The body won't offer to change commit 4.
   Diff stays the same: 4 files, +8/-14 before and after this round.

2. "it is asked in #85" is inaccurate; `Fixes #83` vs `Related to #83`.
   Accepted for the plan's wording: #85 doesn't ask about negative lengths; it treats them as handled by #84. Corrected in PLAN.md. `Fixes #83` stays: #83's seven items are all disposed of: 1, 5, 6, 7 in this PR; 2, 3, 4 as the questions of #85 (cap, `start_connection`, exit code; #85 question 3 adds the line-length limit). The body says the remaining items are asked in #85.

3. Repository checks: Makefile `dune build @install`, `dune runtest`; OCaml CI.
   Accepted. Each of the four commits gets `dune build @install` and `dune runtest` (no test directory exists, so runtest is expected to run nothing; recorded either way) in an OCaml 5.5 opam switch with the package's dependencies. OCaml CI runs on GitHub after the push; I can't read its status here (no API quota), so the judge checks it on the pushed head.

4. Commit vs tree identifiers.
   Accepted and checked. Full trees: MV2 tested commit `bd97c030b3cab284654d05dd17b02b586442692c` -> tree `415f0f9c24b11ff8f26b52eb205018679319541b`; PR head `2660400de061a60fc5b48a66445b8c0799fc86f6` -> tree `415f0f9c...`; rewritten head -> tree `415f0f9c...`; `git merge-base bd97c03 origin/main` = `9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15` = current `main`. Per-commit trees also match the PR's commits (82b3f16d, 0cf23147, eb18fd09, 415f0f9c). The tested source is unchanged, so the live run is not repeated.

5. Verification and disclosure structure incomplete.
   Accepted. The body will have the bold Testing and verification fold (where it ran, before/after, firewall regression, the flaky follow-up ping, untested scope, proof link), then plain folds with the decisive lines of the before, after and regression runs, then `Fixes #83` and the one-sentence disclosure. Models go in the queue item's `models` field for the proof page.

## NON-BLOCKING

1. Lead with behaviour, not identifiers. Accepted for FACTS.md and the body.
2. Mention the clipboard logging change. Accepted.
3. 64-byte path: state the malformed-input precondition. Accepted: "only a malformed message from dom0 reaches it; qubesdb-daemon NUL-terminates the paths it sends".
4. Owner and reuse explicit. Accepted: DECISION.md names the owner of each change.
5. Subject convention overstated; 7516715 is the merge of #82. Accepted: corrected in PLAN.md. Subjects stay short, lowercase, imperative, without a `Module.fn:` prefix, which is what most recent non-merge subjects on `main` look like.
6. Title. Rejected for this revision: commit 4 stays, so "negative body sizes" in the current title is accurate, and a title rename adds churn for no new information. Kind stays `bug:low` (no security boundary crossed: DB and GUI peers are dom0; for qrexec the change only swaps the exception).

CHOICE taken: B (same four commits written again in this lane, trees identical to the tested ones, new messages), with the text changes above.
