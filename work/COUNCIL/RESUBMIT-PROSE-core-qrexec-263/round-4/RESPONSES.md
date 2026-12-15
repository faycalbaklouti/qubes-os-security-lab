# Round 4 (prose): answers to every point

Council item RESUBMIT-PROSE-core-qrexec-263, round 4, kind prose, author Claude Opus 5.5, artifact `body.md` with sha256 `c1e5a75a1e9a6ebbeb3cb478cacb3ef93844583a17276d67a29287684ef7b803` (kept as `rounds/round-4-body.md`). Result: blocking, three valid critiques, one blocking point. Verdicts: GPT 6.3 Astra "ready after the non-blocking changes", Gemini 4 Neon "blocks submission" (one blocking point), Gemini 4 Carbon "ready". The Claude Fable 5.2 critic failed with an empty answer, so council.py ran its spare, Gemini 4 Carbon.

Claude Opus 5.5 wrote these answers and the revision, on 15 Dec 2026. The revision is the artifact of round 5 (`rounds/round-5-body.md`). Round 5 is the arbiter round, because four rounds are done (qubes-submission-council, step 5).

## Gemini 4 Neon (verdict: blocks submission)

Blocking 1, the claim about run 3. Accepted. The record agrees with you: the proof page says "Run 3 repeated every row but the first, with the results of run 1", and `logs/live/3-official-again/` holds `G1-filecopy-named-remotevm.txt`, `regression-test.txt`, `uuid-target.txt` and `install.txt`, but no `G2-filecopy-default-target.txt`. The sentence now reads: "I then reinstalled the official packages and repeated these calls, except the file copy that names no target. Each gave the old result again." "These calls" are the ones the sentence before lists. Run 3 repeated the file copy to a named RemoteVM, the three calls of the regression test (direct, redirected, redirected from `@default`) and both UUID cases, all with the results of run 1 (fold 4).

Non-blocking 1, the `deny` sentence: subject length and first match. Accepted: "A `deny` rule for that RemoteVM still stops the call if it is the first rule that matches ([log](...))." The subject has six words now, and "that RemoteVM" picks up "the RemoteVM the caller named" from the sentence before. The condition is the one the log shows: the `deny` rule on line 29 of the test policy, for the RemoteVM the caller names, comes before the `allow target=` rule on line 30. The call is "denied by policy ...:29", and the relay gets no transport call (case L1). qrexec policy applies the first rule that matches, so the clause states exactly when the limit holds.

Non-blocking 2, "For every call to a RemoteVM" says too much after the `deny` sentence. Accepted: "When a call to a RemoteVM is allowed, `AllowResolution.execute()` gives ...". `execute()` runs only for an allowed call, including an `ask` the user answered (the new `test_135` calls `handle_user_response(True, ...)` and then `execute()`).

Non-blocking 3, the UUID sentence: subject length and the verb "names". Accepted: "So a call now also works when it gives the RemoteVM by UUID." The subject is "a call", and "gives" takes up "can give the target as `uuid:...`" from the sentence before.

Non-blocking 4, "one" three times in the sentence about the relay qube. Accepted: "Both RemoteVMs must use the same relay qube, and the other system must allow the call to the RemoteVM the caller named." The two RemoteVMs are the two of the first sentence of the grounds: the one the caller names and the one the user picks or the rule redirects to. Case L2 of the same log shows why one relay qube matters: a RemoteVM behind another relay qube isn't reached.

CHOICE (keep the settled structure): agreed, kept.

## GPT 6.3 Astra (verdict: ready after the non-blocking changes)

1. "Reinstalling the official packages brought the old results back." reads as if the copy with no target was repeated. Accepted, with the fix of Gemini 4 Neon's blocking point above. Your form named only the file copy to a named RemoteVM. The new sentence names everything run 3 repeated, so the redirect and UUID results after the swap back stay visible too.
2. The reason for the `release4.3` form is vague. Accepted in substance: "`release4.3` builds the transport service inside the list of answer lines, so it needs its own form of the patch." The branch stays the subject. With the commit as subject the checker warns T6, as it did on draft 1 ("The commit doesn't cherry-pick cleanly"). Source: `logs/unit/cherry-pick-onto-release4.3.txt` (conflict in `qrexec/policy/parser.py`) and `patches/remotevm-transport-target-r43.patch`, where the changed line is the element `f"service={transport_rpc}+..."` of `lines.extend([...])`; on `main` it is the local `service = ...` before that list.
3. "full log in the record" doesn't point at the traceback. Accepted: the unit fold note now links `logs/unit/ci-image-earlier-run-run-tests-commit.log` at tracker commit `d0b48fd4`. That log has the `BrokenPipeError` (line 3137) and the result line "48 failed, 358 passed". The link answers 200 to a logged-out reader.
4. to 8. Keep the opening, the title, the issue line, the security grounds, the cause and the UUID sentence, the split of the verification, the folds and the disclosure. Agreed, kept. The model line is checked against the finished record of this round and the next (MODEL-LINE below).

CHOICE (option B, the symptom first, the `[...]` mark): agreed, kept.

## Claude Fable 5.2

No review. Its file holds an empty answer (1 byte, written at 10:50 UTC), so council.py ran the spare critic, Gemini 4 Carbon. The writer gate found Fable 5.2 down from 10:04 UTC and still at 11:33 UTC (`/srv/lanes/.fable.state` on aws2: "up ... anthropic/claude-opus-5-5"). A failed critic is not a review, so Fable 5.2 is not in the review list of the model line.

## Gemini 4 Carbon (verdict: ready)

1. The `deny` sentence: subject length, and the rule has to come before the `ask` or `allow` rule. Accepted, with the fix of Gemini 4 Neon's first non-blocking point. "if it is the first rule that matches" states the order you name in the policy's own terms: qrexec takes the first rule that matches.
2. "names" for a call by UUID. Accepted, with the fix of Gemini 4 Neon's third non-blocking point.
3. The run-3 sentence claims both file copies. Accepted, with the fix of Gemini 4 Neon's blocking point.
4. The first fold's note has a twelve-word subject. Accepted: "Both files carry the comment "same five rules as the rerun kit". It counts the five rules that `kit/repro-setup.sh` writes."
5. The S6 warning on the `Models used:` line. Agreed: the line stays one line with the qualified finding step. Its review list was checked against this round's finished record (MODEL-LINE below), and the answer to the warning is in the lane notes.

CHOICE (keep the structure): agreed, kept.

## Checks on the revision

- `style-check --kind pr-body --repo QubesOS/qubes-core-qrexec --title "policy: pass the resolved target to the RemoteVM transport [sec:mid]"`: 0 failures, 1 warning, S6 on the `Models used:` line, answered as in round 3. 457 visible words, against 436 in round 4: the precise run-3 sentence and the reason for the `release4.3` form are the difference.
- `render_md.py --check`: 0 errors and 27 warnings, all "code block has no language" on the 27 plain log blocks, which are plain logs as in the published `traces.md`.
- The folds are built from the proof folder as published at tracker commit `d0b48fd4` (`git archive`). Against the round-4 body, only the four visible paragraphs and the note of the unit fold changed (`diff`); every log block is the same.

## MODEL-LINE

The line stays as in round 4: `Models used: finding of the redirect case by Gemini 4 Carbon, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.`

- The review list matches the records up to this round. The code council had GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 in all four rounds. On this text, rounds 1 to 3 had GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, and round 4 had GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (the rows marked ok in each SUMMARY.md). Claude Fable 5.2 failed in round 4 and is not named.
- Round 5 has the same author, so council.py starts GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, with Gemini 4 Carbon as the spare. With Fable 5.2 down, the list stays as it is. After round 5, `notes/make_sources.py` compares the list with the rows marked ok in every SUMMARY.md and stops on any difference.
- `text by Claude Fable 5.2 and Claude Opus 5.5`: Fable 5.2 wrote the plan and the text of rounds 1 to 3, and Opus 5.5 wrote the revisions judged in rounds 4 and 5.
