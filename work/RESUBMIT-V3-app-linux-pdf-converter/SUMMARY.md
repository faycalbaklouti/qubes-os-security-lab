# SUMMARY: RESUBMIT-V3-app-linux-pdf-converter

Lane writer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; Fable unavailable at lane start, family.note 2026-12-16T05:47:06Z). No subagents. No refusal fallback answered any turn.
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T05:48Z (no compaction since)
guide read: qubes-app-linux-pdf-converter 2026-12-16T05:48Z

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-app-linux-pdf-converter#67](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/67) `[bug:low]` | keep (one-line `shutil.move()` fix unchanged); commit split; test moved into `TC_ClientCancel` after shape round 2 | 1 -> 2: 9c3ff0b fix, edf8339 tests | 18+/1- -> 16+/1- (tree e8cf9ca -> 4fe8cdf) | CI command as `nobody`: base 95 OK, fix 95 OK, head 96 OK, fix reverted 1 error (EXDEV); pylint same single pre-existing `no-member` on base and head | live RPM runs of 12 Dec still cover `client.py` (identical); new page proof-for-publish/QubesOS__qubes-app-linux-pdf-converter__archive-exdev-revision/ | **held**: PR-67/queue-item.prepared.json (not placed in items/) |

## Why PR-67 is held

Shape round 3 (GPT 6.3 Astra, tree 4fe8cdf) said shrink, and its request is new code, not a removal: copy only on EXDEV and keep every other rename error. It found two cases where `shutil.move()` behaves differently. With a same-name directory in the archive, the original goes inside it. With a read-only archive directory that already holds a same-name file, the file is overwritten where main failed. I reproduced both. In both the original ends up archived and is never lost, the read-only case ends as main already ends in a writable archive, and the trusted output in the same function has always moved with `shutil.move()`. Round 3 is the last round, so I made no edit. The orchestrator decides:

- A (recommended): grant shape round 4 on tree 4fe8cdf. If it says ship, move PR-67/queue-item.prepared.json to JUDGE-QUEUE/items/RESUBMIT-V3-app-linux-pdf-converter-PR-67.json. Bundle, push.md, body and council records are ready.
- B: send the lane back for an EXDEV-only patch. That needs a new patch, a live RPM run and new shape and prose rounds.

## Records

- Council, code item RESUBMIT-V3-app-linux-pdf-converter-PR-67: round 1 plan (blocking, 4 points answered: 2 rejected with evidence, 2 accepted), round 2 shape on e8cf9ca (shrink, removal applied), round 3 shape on 4fe8cdf (shrink, held). RESPONSES.md in every round.
- Council, body item RESUBMIT-V3-app-linux-pdf-converter-PR-67-body: round 1 prose clean (one restoration), round 2 prose clean (cut text taken unchanged). PR-67/body.md is round-2 cut-body.md byte for byte (sha256 98cf7bae8ce8...). Title unchanged, so it was in no round.
- Files: PR-67/{DECISION,FACTS,PLAN}.md, body.md, title.txt, push.md, archive-other-filesystem.bundle, final.patch, final.diff, unit-arms.txt, shape-check.txt, style-check-body.txt, style-check-proof.txt.
- Proof folder to publish: proof-for-publish/QubesOS__qubes-app-linux-pdf-converter__archive-exdev-revision/ (README.md by Claude Opus 5.5, logs/unit-tests-final-tree.log). `git check-ignore`: nothing ignored. Replace PROOF_URL in body.md with its README permalink.
- Duplicates: none. #67 is our only PR for QubesOS/qubes-issues#11393. The issue edit RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11393 is a separate, cleared item that points to this PR. No earlier rework of #67 in items, claimed, done or held.
- Maintainer activity: none (05:11Z snapshot: only the codecov bot). No reply owed, so there is no reply_file.

## Style-check WARNs answered

- body.md, `lead`: the first sentence names `qvm-convert-pdf`, which is the user-facing command, the project term for what fails (W1).
- msg-fix.txt, `prefix` 'client:': the module prefix parallels the maintainers' `server: do not parse arguments on import`; the title has used it since 12 Dec.
- Proof README, `lead` (names `/tmp`, the path the user meets); W11 on line 3 (the function and the two calls are what a reviewer looks for on a proof page); S6 on line 8 (one claim, the tree identity, kept in one sentence).
- shape check: 0 failures, 0 warnings on 4fe8cdf.

## Models for each step (from transcripts and council records)

| Step | Model |
|---|---|
| finding | unknown (attribution.json) |
| verification | Claude Opus 5.5 (live RPM runs, 12 Dec, session K2); Claude Opus 5.5 (this lane: unit-test arms, proof-tree identity, edge-case checks) |
| code | Claude Opus 5.5 (fix and test, 12 Dec, session L1c, transcript in the OpenCode store); Claude Opus 5.5 (this lane: commit split, messages, moving the test) |
| review | earlier unknown; GPT 6.3 Astra (plan round 1, shape rounds 2 and 3) |
| text | Claude Opus 5.5 (prose_writer.py, writer.log model=claude-opus-5-5); GPT 6.3 Astra (cut-only edits and reader, body rounds 1 and 2); Claude Opus 5.5 (this lane: facts, plan, fold layout, one restoration, disclosure sentence) |
| kind judgement | Claude Opus 5.5 and GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, kept bug:low) |

## Tracker notes (not folded in)

- The original proof README (proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev) lists `issue.md` and `pr.md` under Files, but the folder has neither.
