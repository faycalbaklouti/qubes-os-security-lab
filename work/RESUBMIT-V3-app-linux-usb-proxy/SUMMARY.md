# SUMMARY: RESUBMIT-V3-app-linux-usb-proxy (resume of 16 Dec: ben-grande's questions on #65)

ben-grande asked on QubesOS/qubes-app-linux-usb-proxy#65 (closed by us at 10:24 UTC after marmarek's revert 9d4e53d) whether the attachment cache misses domain-delete and other events (inline 4950078642, 17:16 UTC), whether his other changes here caused problems (review 6376499969, 17:20 UTC), and said it's fine to reopen and continue. Two reply items are queued; the continuation branch is ready and tested but not queued, because it depends on ben's answer to the design question.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) `[bug:mid]` (closed) | rewrite, prepared not queued: restore ben's cache with two fixes | 76f979f (fbe494a unchanged), d6a5723 backend fix, 55f67c5 undo-on-failure fix, 59d32b4 tests | old PR head a6c13960 vs 4591e95: 2 files, +40 -2; continuation vs main 9d4e53d: 2 files, +75 -16 (tree 3007858) | TC_30: 3 new tests fail on 4591e95, 18/18 on head, each commit 15/15 on its own, revert arms fail their tests; bare-metal Qubes 4.3.2: cache-only fails, head works (4 cases) | proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-cache-review/ | RESUBMIT-V3-app-linux-usb-proxy-PR-65-ben-inline (reply, in_reply_to 4950078642), RESUBMIT-V3-app-linux-usb-proxy-PR-65-ben-comment (comment); no pr-revision yet |

## Findings (FACTS-65-ben.md)
- domain-delete needs no handling: core-admin deletes only halted qubes, so domain-shutdown has already cleared both sides.
- Missing in fbe494a: the listed Port named the frontend (the #65 bug); a failed attach stayed listed; a failed detach hid a still-attached device.
- ben's other commits: a9dc337 AST-identical, c607f41 same parse result, a0f4b05 no problem found. Solicited review (he asked).

## Councils
- ben-inline reply, round 1: clean, critic GPT 6.3 Astra, 4 cuts taken, nothing restored; final text = cut text byte for byte.
- ben-comment reply, round 1: clean, critic Gemini 4 Neon (GPT 6.3 Astra returned an empty answer); 2 deletions taken, 3 facts restored (RESPONSES.md). A first attempt of both rounds was killed by a 120 s command deadline; its partial folders are kept in lane tmp/council-killed, outside the record.
- Continuation shape: round 1 shrink (1 blocking point, fixed), round 2 ship on tree 30078581ca317da59eab9275ae63d926fcf9a918.
- Every round has RESPONSES.md. No plan round for the replies: the brief fixed the decision (answer in place, ask one question); PLAN.md in PR-65/ben records that.

## style-check
- reply-inline.final.md and comment.final.md (--kind reply): 0 failures, 0 warnings.
- Proof README (--kind issue): 0 failures, 0 warnings. Commit messages: 0/0 each. Branch (--kind shape): 0/0.

## Models, per step (from this lane's transcript and the council records)
- Event review, finding of the three missing cases, review of ben's commits, tests, branch code, unit and end-to-end runs, FACTS, proof README, responses, queue items: Claude Opus 5.5 (every assistant message in out.jsonl is claude-opus-5-5).
- Reply texts: prose_writer.py on Claude Opus 5.5 (WRITER-OUT model=claude-opus-5-5), edits after the cut by Claude Opus 5.5.
- Critiques: GPT 6.3 Astra (inline reply round, shape rounds 1-2), Gemini 4 Neon (comment reply round, critique only).
- Cherry-picked commit 76f979f is ben-grande's fbe494a, unchanged.

## For the orchestrator
- Post the inline reply before the comment (the comment refers to it). Both target the closed #65; PROOF_URL is the proof folder above.
- Continuation details and what to do for each answer from ben: NOTES.md, section "Continuation".
- perf3bm left clean: stock qubes-usb-proxy-dom0-4.3.6 with rpm -V clean, 0 throwaway qubes, LOCK released.
