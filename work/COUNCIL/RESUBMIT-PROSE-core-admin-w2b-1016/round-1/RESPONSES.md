# RESUBMIT-PROSE-core-admin-w2b-1016, round 1 (plan): answers

Author: Claude Opus 5.5. Critics that answered: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. The first attempt of this round ended incomplete during a provider outage (round-1-attempt-1).

## Gemini 4 Carbon

- B1 untested scope, 4.3 status, title: fixed. Visible: "I didn't run a real suspend and resume, after which every qube asks for the time at once. The bursts stand in for it." and "Qubes OS 4.3 has the same scripts, and the commit cherry-picks onto `release4.3` without a conflict." The title is push.md step 2 (the judge sets the commit subject plus the tag).
- B2 unexplained 20 of 24: fixed. After the table: "With a working clock qube, 13 to 22 of 24 calls at once got the time on stock on this test system, so 20 of 24 is a normal result here." The range is on the linked page (its table for the nested test system).
- B3 sentence 1: fixed ("Qubes can stop getting the time when the clock qube accepts time requests and never answers them."; no code names, main clause first, one proposition).
- B4 folds: partly fixed. The repeated 7, 7a and 7b runs are left to the test record, as asked. Kept: runs 1 to 3 (set-up merged into run 1), the recovery case, which the third table row reports, one fold per run, the bare-metal burst check, which backs a visible sentence, and unit tests with CI. Scrubbed in the fold copies: the lock path and test path of the bare-metal host, its network connection name, "nested" in the set-up line and the KSM field of one header line; each fold that has an edit says so. PROOF_URL is the queue format's token.
- B5 model line: fixed. "finding by unknown, verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5." The replaced commits were Gemini 4 Carbon's; the code lane rewrote them (Claude Fable 5.2 the scripts and tests, Claude Opus 5.5 the skip condition and the message), so the patch step names those two. Claude Fable 5.2 and Gemini 4 Carbon in the review step are the earlier reviews of 11 Dec from RESUBMIT-ATTRIB.
- NB lock remark: fixed; the text doesn't mention a lock.
- NB behaviour-change sentences: fixed in substance; one paragraph states the 20 s consequence once, without repeating table numbers.
- NB W12: fixed ("the 10-second connection timeout of `qrexec-client` itself").
- NB semicolons: fixed; none in the visible text.
- NB "keeps the clock": fixed ("on a timeout it leaves the dom0 clock unchanged").
- NB terms and tense: fixed ("clock qube" in prose; `ClockVM` only inside the quoted message; past tense only for the runs).
- NB trade-offs: agreed (bug for DoS only, "Related to", the 20 s reason).

## Gemini 4 Neon

- B1 opener: fixed as Carbon B3; the table numbers aren't repeated in prose.
- B2 missing facts: fixed (4.3 status, the suspend and resume limit, the normal-use and unit results, the earlier version of the commit in the package, noted in the run-2 fold, and the 20 of 24 context).
- B3 unqualified #253: fixed (QubesOS/qubes-core-admin-linux#253).
- B4 folds: fixed as Carbon B4; summaries say what each fold shows; no "arm" in summaries; the body is 39 KB.
- B5 model line and title: as Carbon B5 and B1.
- NB lock note and reference form: fixed (no lock mention; "Related to QubesOS/qubes-issues#11373").
- NB D0 issues: fixed (W12, "leaves the dom0 clock unchanged", no semicolons, one parenthetical at most).
- NB no attacker framing: agreed; the text names no attacker or compromise.
- NB headroom: fixed ("a normal answer took about 0.5 s in every run").

## GPT 6.3 Astra

- B1 untested case: fixed as Carbon B1.
- B2 "answers slower than 20 s fail": fixed. "Both now kill it if it hasn't exited after 20 seconds, print one line and exit 1." and "So a call fails if it hasn't ended after 20 seconds, even when the clock qube sent a date first. The calling qube still gets that date with exit 1, and `qvm-sync-clock` doesn't use it."
- B3 three runs in one fold: fixed. The recovery case has one fold per run; the repeated 7, 7a and 7b runs moved to the test record.
- NB lead: fixed with your sentence, adapted.
- NB "about 30": fixed ("Once enough requests are held"; the numbers stay in the table, compared at 28 and 54 s).
- NB "keeps the clock" and the pipe-buffer case: fixed ("leaves the dom0 clock unchanged"; "That includes a clock qube that sends more than a pipe buffer after its date, whose date `qvm-sync-clock` used to take.").
- NB lock note: fixed (no lock; the limit sentence points to QubesOS/qubes-core-admin-linux#253).
- NB which code ran: fixed in the run-2 fold ("its two scripts are byte-identical to this branch, and only the test module differs"). The column stays "With the commit", the label used across these PR texts.
- NB references, kind, model line: agreed and done; the priority re-check is the orchestrator's (SUMMARY.md).
