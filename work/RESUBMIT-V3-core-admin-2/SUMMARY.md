# RESUBMIT-V3-core-admin-2: summary

Lane model: Claude Opus 5.5 (lane.conf; the writer gate put this lane on Opus because Fable 5.2 access is constrained). The transcript /srv/lanes/RESUBMIT-V3-core-admin-2/out.jsonl has only anthropic/claude-opus-5-5 assistant messages. Nothing was pushed, posted or mailed.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#1041](https://github.com/QubesOS/qubes-core-admin/pull/1041) `[bug:low]` | keep code and commit; new body (`pr-keep`) | 1 (unchanged: 452403495fdd, tree 38f107f4; the test split is deliberately not done, see below) | 3 files, +39 -6 before and after | unchanged tree: existing unit runs (2 failed on `main` with the test, 42 passed with the fix), lint, and the three live arms on Qubes OS 4.4.1 still hold; no new run needed | proof-for-publish/QubesOS__qubes-core-admin__deferred-template-tags (published folder with a corrected README only) | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-2-PR-1041.json |

## #1041: what changed and why

- Body: the "Security grounds" paragraph is gone (D4.9; the user flagged it in comment 7753553696), and so is the "no Tor bypass, IP address leak or code execution" sentence. The security claim becomes the sentence already used in the #11418 issue edit. The paragraphs ben-grande quoted in his review stay word for word (D3.8, limited to the obsolete claim, as plan round 1 asked). One visible sentence states the open limitation (a later `pre-set` handler can refuse after `active_template` was set). Testing sits in the bold spoiler, with three plain folds holding only the decisive lines (stock A2, patched A2, unit tests). The old ~1400 lines of folds are gone. The body ends with `Fixes QubesOS/qubes-issues#11418` and the one-sentence disclosure.
- Proof page: the README carried the same "compromised qube" framing, so it gets the same one-sentence correction, the "isn't a security issue" sentence from #11418, no `Models used:` line (the pipeline writes the table), and the disclosure sentence. Every other file is byte-identical. The body links it as PROOF_URL. `git check-ignore` matches only `!proofs/**/*.log` negations, so no file is ignored.
- Code: not pushed. ben-grande's inline objection to writing in `pre-set` is open. Our 15 Dec comment asked him whether to close the PR, and nobody has answered. This lane's shape round (GPT 6.3 Astra) answered `shrink`: remove both production hunks and the tests, which means no core-admin change. That matches the extension-side deferral we proposed. So the shape round on the shipped tree is not clean, and the recorded reason is that the remaining action is closing #1041, which waits on the maintainer. No code goes out in the meantime. The 15 Dec "tests in their own commit" rule (C4.7) stays open for the same reason: a split force-push would put the disputed design back in front of the reviewer without answering him. Split it on any substantive revision.

## For the orchestrator

- If ben-grande (or marmarek) answers "close": drop RESUBMIT-V3-core-admin-2-PR-1041 and close the PR. The extension change (qubes-core-admin-addon-whonix and -kicksecure; prototypes in REV-1041-BEN/evidence/scratch) is non-security work, so it is your and the user's call under the 14 Dec stop.
- If he wants the PR kept with changes: hold this item and brief a code revision (Fable or Opus), with the tests in their own commit.
- REV-1041-BEN-issue-11418 is still held for its retitle partner. The #1041 title already carries `[bug:low]`, so that pairing condition is met and the issue edit can go.

## Council record (aws: COUNCIL/)

| Round | Kind | Critic (actual) | Result | RESPONSES.md |
|---|---|---|---|---|
| RESUBMIT-V3-core-admin-2-PR-1041 round 1 | plan (PLAN.md, DECISION.md, FACTS.md) | GPT 6.3 Astra (the only valid critique) | blocking, 5 points, all accepted and applied; choice "A with a constrained version of 1" | yes |
| RESUBMIT-V3-core-admin-2-PR-1041-shape round 1 | shape on tree 38f107f496626a5c92541174a4bcc3f8f54e8b49 | GPT 6.3 Astra | shrink (no core-admin change), answered: no code pushed, PR waits on the maintainer | yes, TREE.txt there |
| RESUBMIT-V3-core-admin-2-PR-1041 round 2 | prose (cut and reader) on body.md | GPT 6.3 Astra | clean; 2 cuts taken, nothing restored | yes |

The queued body.md is byte-identical to round-2/cut-body.md. The title is unchanged, so there is no title file.

## Style checks and WARN answers

| File | Kind | Result | WARN answered |
|---|---|---|---|
| PR-1041/body.md | pr-body, title "Set active_template before template changes [bug:low]" | 0 FAIL, 1 WARN | S6 on the disclosure sentence: the rule asks for exactly one sentence, so it stays one sentence |
| PR-1041/commit-msg.txt | commit-msg | 0 FAIL, 0 WARN | - |
| branch fb2b66d8..452403495fdd | shape | 0 FAIL, 1 WARN | size: 31 changed non-test lines, one over the mark. Most of them are the signatures, docstrings and decorator of the new helper and handler, and the logic itself is the one moved `active_template` assignment. The shape critic would remove the hunks entirely rather than shrink them, see above |
| proof README | issue | 0 FAIL, 1 WARN | S6 on the disclosure sentence, same reason as the body |

## Model record (per step)

| Step | Model |
|---|---|
| Finding | Claude Fable 5.2, Gemini 4 Neon, Gemini 4 Carbon (lane EXP-U36 transcript) |
| Verification | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (EXP-U36-ver); live and unit runs by Claude Fable 5.2, section G repeat by Claude Opus 5.5 (EXP-U36-01-FABLE); this lane's state re-check by Claude Opus 5.5 |
| Code (kept) | Claude Fable 5.2 (EXP-U36-01-FABLE, attempt-* transcripts); commit message revised by Claude Opus 5.5 |
| Review | earlier: EXP-U36-01-FABLE council (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5), REV-1041-BEN council (same three non-Claude). This lane: GPT 6.3 Astra in all three rounds |
| Text | body by Claude Fable 5.1 (prose_writer.py, MODEL claude-fable-5-1), keeping quoted sentences of the earlier Opus 5.5 body; cuts by GPT 6.3 Astra; FACTS, plan, decision, disclosure sentence and proof README correction by Claude Opus 5.5 |
| Kind judgement | `[bug:low]` by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (COUNCIL/REV-1041-BEN-kind), proposed by Claude Opus 5.5 |

RESUBMIT-ATTRIB/attribution.json has no entry for #1041 (the PR was opened after it was generated), so the earlier steps come from the EXP-U36, EXP-U36-ver, EXP-U36-01-FABLE and REV-1041-BEN lane records and transcripts.

## Files (aws: RESUBMIT-V3-core-admin-2/)

PR-1041/: DECISION.md, PLAN.md, FACTS.md, NOTES.md (skills and guide lines, owner note, duplication count), SHAPE-CONTEXT.md, final.diff, commit-msg.txt, TREE.txt, body.draft.md (prose_writer output), body.md (final), push.md, queue-item.json, logs/ (style checks). proof-for-publish/QubesOS__qubes-core-admin__deferred-template-tags/.
