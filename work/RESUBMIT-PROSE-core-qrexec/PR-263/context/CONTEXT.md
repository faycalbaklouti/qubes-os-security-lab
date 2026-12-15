# Context for the critics: text of QubesOS/qubes-core-qrexec#263

The artifact is the plan (round 1) or the PR body, `body.md` (later rounds), for our open pull request https://github.com/QubesOS/qubes-core-qrexec/pull/263. anthropic/claude-fable-5-2 wrote the text of rounds 1 to 3. For rounds 4 and 5 anthropic/claude-opus-5-5 revised it: since 15 Dec 2026 at 10:04 UTC Fable 5.2 doesn't answer, and the writer gate moved this lane to Opus 5.5. So the author of rounds 4 and 5 is Opus 5.5, and the council picks its critics accordingly. `body.md` is the text exactly as it would be posted; the title stays as it is.

## The other files next to this one

- `PLAN.md`: the plan with its options, and at its end the decision taken after round 1 (later rounds only).
- `FACTS.md`: the code lane's fact list for this text, written from the final diff and the proof page. After it was written, the publisher replaced the placeholder `<PROOF>` in it with the permalink of the proof page, so a path such as `<permalink>/logs/live/setup.txt` means the file `logs/live/setup.txt` in the same proof folder.
- `remotevm-transport-target-main.patch`: the one commit that replaces the PR's only commit (commit `f2ac6b7`, tree `ce404c673990757b8aa7b1de00735face6451a8a`, on `main` `af105736`), with its commit message. Its council (plan, patch, shape) is finished and clean; the code is not under review here.
- `proof-README.md`: the proof page the body links, as published at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md (sha256 `9620bb16316069be9134dc5dfc165a96c9fa70caee3c022f11cee0f6037a1c70`). Every number in the body must be in the body or on this page.
- `traces.md`: the six folds as published beside that page. The body's folds are these with four changes (decision at the end of the plan, and round 2): one field of the log header lines is replaced by `[...]`; the first fold starts with a note and ends with the published script `kit/repro-run.sh`; the regression fold also has the two official-package logs `logs/live/1-official/must-keep-working.txt` and `logs/live/1-official/G4-local-ask.txt`; the unit fold starts with a note and also has `logs/unit/ci-image-earlier-run.txt` and `logs/unit/ci-image-socket-test-30-runs.txt`. The five added files are in the proof folder at the same tracker commit as the page. A check after each build compares every block with its file in the proof folder: 18 are identical and 9 differ only by the cut field.
- `round-1-RESPONSES.md`, `round-2-RESPONSES.md`, `round-3-RESPONSES.md`, `round-4-RESPONSES.md`: the answers to every point of rounds 1 to 4.
- `limits-official.txt`: the log the new link in the security grounds points at, `proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/limits-official/limits.txt` at the same tracker commit `d0b48fd4` (the PR's earlier record, for its first commit, with the official packages). It shows the `deny` limit (case L1) and a RemoteVM behind another relay (case L2).
- `repro-setup.sh`: the published `kit/repro-setup.sh`, whose five policy rules the new clause in the first fold's note refers to.
- `issue-10914.md`: the issue the PR fixes, filed by marmarek.

## State of the thread (read anonymously on 14 Dec 2026, 19:22 UTC; unchanged in the snapshot of 15 Dec 2026, 09:56 UTC)

Open, not a draft, head `b545286f`, base `main`, assigned to marmarek. No review, no review comment and no comment by a person; the only comment is the Codecov bot's. Nobody has quoted a sentence of the present body. The present body is not an input: the text is written again from FACTS.md and the diff (D2.9). The judge who posts the body pushes the revised commit in the same action, so the text never describes code that is not on the branch.

## Rules that are fixed for this text

- The title stays `policy: pass the resolved target to the RemoteVM transport [sec:mid]`.
- A `sec` item states its four grounds in the first lines: who the attacker is and what they control, which boundary is crossed, the precondition and how common it is, what was shown.
- The first sentence says what the user sees, with no file, function or option names.
- The full before, after and regression traces stay in the body, folded in `<details>` (a decision of the account's owner on 14 Dec 2026). The visible text has to stand without them.
- The last lines are the issue line, then `Models used: ...`, then `Written with AI assistance.`.
- The repository's typical sizes are reference data, never a pass or fail line. Judge the prose at the level of word, sentence and text (D0).
- The mechanical checker fails a body that names KSM outside a timing or memory claim, folds included.

## Checker result on `body.md` (later rounds)

`style-check --kind pr-body --repo QubesOS/qubes-core-qrexec --title "<the title>" body.md`: 0 failures, 1 warning. The warning is S6 `long_sentence` on the `Models used:` line, which lists five steps and the reviewing models. Two critics of round 1 asked for `finding of the redirect case by` instead of `finding by`, because the issue's case was reported by marmarek, and all critics of rounds 2 and 3 kept it. The body ends with one newline; its length is far below GitHub's 65,536 characters. All 27 folded files have the sha256 of the published files at tracker commit `d0b48fd4`; 9 of the blocks differ from their file only by the cut header field.

## The model line in rounds 4 and 5

`text by Claude Fable 5.2 and Claude Opus 5.5`: Fable 5.2 wrote rounds 1 to 3, Opus 5.5 revised for rounds 4 and 5. `review by` names the critics of the code council (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, four rounds) and every critic that answered on this text: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 in rounds 1 to 3, and GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon in round 4, where the Claude Fable 5.2 critic failed. This round's third critic is the one council.py runs for an Opus author. With Fable 5.2 still down, that is the spare Gemini 4 Carbon again. The list is checked against this round's record before the item is queued.

## Where round 1 stands (later rounds)

Round 1 judged the plan: three critiques, all blocking, seven blocking points. The decision at the end of `PLAN.md` and `round-1-RESPONSES.md` say what changed. In short: no table in the visible text (the critics disagreed; the plan's option B was taken), the observed result inside the security grounds, the limit on `deny`, the commit message's sentences for cause and fix, first person and the test layout in the verification, the folds completed, and `finding of the redirect case` in the model line.

## Where round 2 stands (round 3 and later)

Round 2 judged the body: three critiques, all blocking, five blocking points, and all three chose the same shape (no table, the symptom first, the `[...]` mark with a note in the first fold). `round-2-RESPONSES.md` answers every point. The five blocking points and what changed:

- The redirect demonstration was a test call, not a file copy (two critics): "A test call redirected with `target=` also ran in the RemoteVM the caller named."
- The unit fold left out an earlier extra failure on the commit: its note states it and the 30 repeats, and the fold shows both logs.
- The policy printed in `setup.txt` is older than the one the runs used: the first fold's note says so and points at `kit/policy.in`.
- The verification did not state the results after the fix for the redirects and the call by UUID, nor the results on `main`: it does now.

The non-blocking points on wording (pronouns, tense, one term per referent, subjects) are applied as the answers say.

## Where round 3 stands (round 4)

Round 3 judged the body: clean, three valid critiques, no blocking point. `round-3-RESPONSES.md` answers every non-blocking point. The text changed for these:

- The `deny` limit had no evidence on the linked page (D6 row 9). Its sentence now links the log that shows it (`limits-official.txt` above).
- The cause names `@default` and uses the issue's term, the transport RPC, without the transport string.
- The grounds say "I reproduced this with the official packages on Qubes OS 4.3.2." instead of the fragment "Shown on ...:"; dom0 logged the file copy "as allowed to" the RemoteVM picked in the prompt; the attacker is the subject of the calling-system sentence; "chooses" is in the present tense.
- The UUID behaviour change has its own sentence.
- The verification is two paragraphs: the live run on 4.3, then `main`, the new tests, `release4.3` and the link.
- The first fold's note names the `+uuidredir` rule and says what the five rules in the policy comment are.

## Where round 4 stands (round 5)

Round 4 judged the revised body: blocking, three valid critiques, one blocking point. GPT 6.3 Astra said "ready after the non-blocking changes", Gemini 4 Neon "blocks submission", Gemini 4 Carbon "ready"; the Claude Fable 5.2 critic failed with an empty answer. `round-4-RESPONSES.md` answers every point. What changed:

- The blocking point: "Reinstalling the official packages brought the old results back." claimed more than run 3 shows, because run 3 didn't repeat the file copy that names no target (the proof page: "Run 3 repeated every row but the first"). It now reads "I then reinstalled the official packages and repeated these calls, except the file copy that names no target. Each gave the old result again."
- The `deny` sentence has a short subject and the first-match condition. The cause sentence is limited to allowed calls. The UUID sentence uses "gives" instead of "names". The sentence about the relay qube names both RemoteVMs without three "one"s.
- The reason for the `release4.3` form is precise: that branch builds the transport service inside the list of answer lines. The unit fold's note links the log with the `BrokenPipeError`. The first fold's note has a short subject.

Four rounds are done, so this round is the arbiter round of qubes-submission-council (step 5).
