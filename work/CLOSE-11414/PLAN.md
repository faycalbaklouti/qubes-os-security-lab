# Plan: closing comments for qubes-issues#11414 and qubes-core-admin#1033, and the tracker note

## Problem

Two maintainers answered our issue and its fix PR. marmarek on the issue, quoting our Expected behavior: "Is it really? @HW42 do you have some opinion on this? I'd say currently it works as intended." ben-grande on the PR: "I don't think this analysis is correct. A disposable template private volume shouldn't hold any secrets as it can be the base of multiple disposables". marmarek on the PR: "See my comment in the related issue." HW42 had not answered at 15:19 UTC.

We accept that and close both items; a judge posts at or after 18:00 UTC and re-reads both threads first. Fixed by the task (CONSTRAINTS.md): at most two sentences per comment, then `Written with AI assistance (<steps and models>).`; a brief plain thanks; no argument, no defence or re-explanation of the analysis; no new work proposed.

## Options that were weighed (round 1 judged these)

- D0, close now or wait for HW42. The task says close. Closing stays reversible: HW42 can still answer and a maintainer can reopen.
- D1, the issue comment's first words. A: the maintainers' conclusion as the reason ("The current behavior is intended, so ..."). B: the answer to "Is it really?", then the decision. C: a pointer only.
- D2, the PR comment: the same decision in the PR's terms, no recap of ben-grande's point.
- D3, the thanks: a second sentence after the decision.
- D4, ben-grande's ideas: not mentioned.
- D5, the limit announced for #1026 in the body of #1033 ("I'll limit it in #1026 the same way before it can be merged."). a: not in the comment. b: one clause in the PR comment.
- D6, HW42's pending opinion: not mentioned, no offer to reopen.
- D7, the disclosure line: this reply first, then the original item's steps as the attribution record lists them.
- D8, the tracker note. a: a dated status block on the proof page plus the index row. b: the block only. c: rewrite the page.

## Decided after round 1 (reasons and each critic's points: round-1/RESPONSES.md)

- D0: close both. The issue closes as "not planned". The reply needs no code change, so the one-hour wait applies, not the 24-hour one; at 18:00 UTC the last maintainer comment (15:12 UTC) is 2 h 48 min old, and no formal review exists. Precedent for a quick self-close after a maintainer's answer: [core-admin#985](https://github.com/QubesOS/qubes-core-admin/pull/985#issuecomment-7104603626) ("makes sense, closing", seven minutes after [marmarek's answer](https://github.com/QubesOS/qubes-core-admin/pull/985#issuecomment-7104424384)) and ben-grande's own [qubes-issues#10882](https://github.com/QubesOS/qubes-issues/issues/10882#issuecomment-4465657943) ("I was wrong."). One critic would close the PR now and leave the issue open 24 hours for HW42; the task fixes closing both, so this goes to the orchestrator in SUMMARY.md. If anyone answers before posting, the judge holds the item.
- D1: B, and nothing in either comment calls the behavior intended. All three critics: "as intended behavior" states marmarek's "I'd say" as settled while his question to HW42 is open (W4, T7). The comment opens with "No", names the Expected behavior and says it was an assumption, "not a documented rule". That is checked: the `--paranoid-mode` entry of `qvm-backup-restore(1)` on `main` lists only two skipped parts (dom0 home directory, PCI assignments), and qubes-doc mentions paranoid mode once, in release notes. Evidence for answering the question: D3.9 and rule 10 of the issue study ("answer what a maintainer asks, exactly"); D5.1 puts the answer first.
- D2: the same concession in the PR's terms ("The rule this PR enforces was my assumption"), so each thread stands alone.
- D3, D4, D6: as planned; all three critics agree.
- D5: a, all three critics. #1026 stays out of both comments. The tracker note withdraws our note that #1026 needs the limit, and SUMMARY.md tells the orchestrator that #1026 must not be revised with it.
- D7: one parenthesised last line as the task fixes it; a sentence boundary inside the parentheses instead of a semicolon; the critics named are those whose critiques of the text were valid, checked against their session records. One critic recommends moving the original attribution into a `Models used:` line in the two bodies; the task fixes the combined line, so that goes to the orchestrator.
- D8: a. The block attributes each view to its author (marmarek quoted in full, ben-grande paraphrased with a link), says what we withdraw, links #1026 with its repository, and describes the runs without "today". The index row gets the outcome in its first cell and neutral wording in place of "Stock leaked host dvm secret". Not (c): the record stays as published and the retraction is shown on top of it. A search of the tracker for 11414, 1033 and the folder name finds this page, the index row, the generated submissions list and the action log, so no other page counts the finding.

## Changed after rounds 2 to 4 (each point: that round's RESPONSES.md)

- Issue comment (round 2, clean): "not a documented rule" is dropped. One critic: the concession is complete without it, and it can read as a hint about the documentation. The comment says "my own assumption".
- PR comment (round 3, clean): two critics asked for another first sentence. It now has "I" as its subject and names the PR once: "I based this PR on my own assumptions".
- Disclosure line of both comments: one comma-separated list, the original steps in the record's order, then this reply and its review. No labels, no full stop or semicolon inside the parentheses.
- Tracker note (round 4, blocking, 4 points): it withdraws the report as a bug and as a security issue, states our assumption on the page itself, gives ben-grande's whole point and marmarek's open question to HW42, withdraws the whole item about #1026, ends with the test records sentence, and carries its own model line, so the checker's `--kind issue` run on the inserted text passes. The index row reports every run.

## Changed after rounds 5 to 7 (each point: that round's RESPONSES.md)

- Issue comment (round 5, clean, three verdicts "ready") and PR comment (round 6, clean, three verdicts "ready"): no change. These are the texts to post.
- Tracker note (round 7, blocking, 2 points): the edited proof page failed the style checker as a whole, and the note's model line was not the page's last line. D8 stays option a, with two additions. Eight lines of the test record change so the page passes: they name the test qubes by role, drop "three-arm" and say what KSM is. No result, number, hash or file name changes, and the issue and the PR link the page at a fixed commit, which keeps the text as posted. One page-level model line is the page's last line: the original steps as the attribution record gives them for #1033, then the status note and its review.
- Not option c, a rewrite of the page. `git blame` shows who wrote it (page-blame.txt): 32 of its 42 non-blank lines, every sentence among them, come from the judge's republish at a909faa (Claude Opus 5.5). After this edit the first version (d8ffeed, a lane that ran mostly on Gemini 4 Neon) is left with the title, two headings, a table separator and four lines of version and hash data.
- Status note: two paragraphs. ben-grande's second point names what it is about ("if such a volume does hold secrets, they can be exposed without a restore in paranoid mode too"). The assumption is stated once, followed by "The `qvm-backup-restore` manual page has no such rule." The two withdrawn passages are listed without a single reason, because they rest on two premises. The last sentence no longer says "as published".
- Index row: an agent in the first cell ("we closed it unmerged"), "the reported behavior" for "it", past tense, and all three unit-test runs.
- A commit subject for the tracker commit, so the judge writes no text.

## Changed after round 8, and the arbiter round (each point: round-8/RESPONSES.md)

- Round 8 (tracker note): all three critics found the two round 7 points resolved. Two verdicts were "ready" and "ready after the non-blocking changes". One critic blocked on a new point: the proofs index as a whole has 53 checker failures before and after this edit, none on our row.
- Accepted from round 8: "disposable template" for "template" in three places, one parenthetical on the KSM line, a model line that also names the record edits, and "with the changed file swapped into it" in the index row. Added on our own: the sentence that the page names the test qubes by role, which the proof rules ask for, and a commit subject for the row alone.
- D9, the index as a whole. A: publish the row with the page, the index is checked row by row, and its other rows are reported as their own item. B: publish the page now and hold the row until the whole index passes or the user rules. C: clean the whole index in this commit. The author's reading is A (CONSTRAINTS.md gives the rule texts and what the 53 failures are). Round 8 was this text's fourth round, so round 9 is the arbiter round the council skill prescribes. The lane follows what at least two of the three arbiters choose, and B if all three differ.

## Decided in the arbiter round (each point: round-9/RESPONSES.md)

- D9: A. All three arbiters chose it and none had a blocking point, the critic that raised the point in round 8 included. The judge publishes the index row with the page edits in one commit, with the first commit subject. The second subject is not used.
- The other rows of the index stay out of this item. Their re-check is a follow-up for the orchestrator in SUMMARY.md, with the deadline of the 48-hour rule (15:17 UTC on 16 December 2026) and the question whether the checker should get a mode for index rows.
- No text changed in or after round 9. One non-blocking rewording of the sentence about role names was rejected.
- Round 9 ran twice. The first attempt, at 18:08 UTC, ended without a result when the lane host restarted its lanes, and counts as not done.

## Rounds

Round numbers run across the item. Per text: issue comment 1 (plan), 2, 5; PR comment 1, 3, 6; tracker note 1, 4, 7, 8, and 9 as the arbiter round.

## Texts

comment-11414.md, comment-1033.md and tracker-note.md in this folder.
