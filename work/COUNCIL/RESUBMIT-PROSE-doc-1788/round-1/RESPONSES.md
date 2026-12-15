# RESUBMIT-PROSE-doc-1788, round 1 (plan): answers

Author: Claude Fable 5.2, lane RESUBMIT-PROSE-doc, 14 Dec 2026 20:55 UTC. Critics: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5. Result of the round: blocking, 7 blocking points. Every point is answered below. The text written after this round is `PR-1788/body.md` in the lane dir, which goes to round 2.

## The choice between B and C

GPT 6.3 Astra and Claude Opus 5.5 chose B (four paragraphs and a table of three rows), Gemini 4 Neon chose C with the two outcomes in prose and blocked on the table. The council rule is that the maintainers' preference decides, not the count. The evidence is on Neon's side: the maintainers' own security-relevant PRs have a median of 27 visible words and a p90 of 133 (`PRS.md` section 6), qubes-doc bodies a median of 14, and the checker counts table words as visible. The reason GPT and Opus gave against C was that it hides two outcomes behind the folds: the page's commands exit with status 0 on a modified last part and keep the complete image, and the changed commands stop with only verified data extracted. Both are now in the visible text, the first with its five output lines, so the table is not needed for them.

Chosen: C as amended. No table and no per-row run counts. The total (53 of 56 against none) appears once. Each fact appears once.

## GPT 6.3 Astra

| Point | Answer |
|---|---|
| B1: the opening overstates the result and mixes the symptom with its cause | Accepted. Sentence 1 is now the symptom with "can": "The "Emergency backup recovery (v4)" page can leave you with modified data in the restored files even though the integrity check fails." The order of operations is the first sentence of paragraph 3. |
| B2: "100 MiB at most" is a bound the evidence doesn't establish | Accepted. The text says "(100 MiB in these tests)". |
| B3: the folds name generated scripts instead of the commands, carry no raw-log links, and the FACTS links are malformed | Accepted. A first fold holds `logs/00-commands.txt` as published (the commands of steps 6 and 8 for the page, the change and the revert). Every fold starts with a permalink to its raw log, with line anchors where the fold is a range. The folds are cut from the published files, which I fetched from the permalinks (HTTP 200 for the six log files at tracker commit `f54a159d`), not from the lane copy. The ranges equal the code lane's folds byte for byte, except that leading blank lines of whole files are dropped. The body is 55,396 characters. |
| N1: keep the title and `[sec:low]` | Kept. |
| N2: attacker and boundary right after the symptom, no estimate of usage, say that the runs show changed bytes only | Accepted. Paragraph 2 names the attacker, what they need and the integrity protection, then the affected procedure in the page's own terms ("meant for when no Qubes OS system is available"), then what was shown and "No targeted change was tried." The word "rare" is gone. |
| N3: cause and new ordering, not a second description of the results; alternatives stay in the proof | Accepted. Paragraph 3 has the cause and the change, close to the commit body. `mktemp`, the 2020 commit and the timing stay in the commit message and the proof. |
| N4: keep the three-row comparison, separate error messages from the exit status, give the XML row its 13 of 16 | The table is dropped (see the choice above). What the point asks for is kept in prose: sentence 2 and its five verbatim lines show the errors and "[step 8 exit status 0]" side by side, and the status after the change is named as tar's. The 13 of 16 for `qubes.xml` is in the folds and on the proof page. The text gives only the total. |
| N5: the aggregate once, where the backups were made and restored, untouched backups, GNU tar as the one limitation | Accepted. "53 of 56" appears once. Paragraph 4: "I restored the backups in a Debian 13 container without Qubes tools." Untouched backups in the three modes follow. GNU tar is the one untested item. |
| N6: plain program names, code formatting for literals | Accepted. scrypt, gzip and tar are plain words. Backticks are on `qvm-backup-restore`, `/tmp`, `qubes.xml`, `r4.3` and the blob id. |
| N7: steps 1 and 7, the earlier head and the earlier run stay out; r4.3 as a plain statement; no closing line; re-read the thread | Accepted. The r4.3 sentence says that the file is the same and the commit applies. No issue line (FACTS 29). The thread had no comment or review in the snapshot of 19:17 UTC, and the judge re-reads it before the edit (push.md, step 1). |
| N8: Claude Opus 5.5 as the finder, and the proof README should agree | Accepted for the line. The README is in the published tracker, which this lane can't edit. The mismatch goes into the lane summary as a follow-up for the tracker. |
| N9: D0 and D6 on the assembled text, fold summaries included; no heading for the grounds | Accepted. Checker on the assembled body with the title: 0 failures, 0 warnings. The fold summaries were re-read and two reworded. The grounds have no heading and no label. |

## Gemini 4 Neon

| Point | Answer |
|---|---|
| B1: redundant structure and a table of trial counts | Accepted. See the choice above. |
| B2: the planned first sentence (causative, agentless passive, outcome stated twice) | Accepted in substance. "has the reader extract" and "before it is verified" are gone. scrypt is the subject of the cause sentence ("scrypt checks a part only after writing out all of its data, and steps 6 and 8 pipe that output into gzip and tar"). The outcome is stated once, in sentence 1, and paragraph 2 points back to it ("needs no passphrase to do this"). Sentence 1 itself keeps the page as its subject and states the symptom, because D2.1 and this lane's brief put what the user sees first, and GPT's blocking point asks for the same. |
| B3: `traces.md` unchanged lacks the commands and the raw-log links, and fold 2's summary is passive | Accepted. Commands fold and permalinks as in the answer to GPT B3. New summary: "With this change: step 8 stops at the modified part with exit status 2 and extracts no changed byte". The summary of the revert fold is active too. |
| N1: the scrypt error line as a caveat | Accepted. Sentence 2 says that step 8 prints errors, and the five lines show them. |
| N2: qualify "100 MiB at most", note `$TMPDIR` or `/tmp` | Accepted for the bound ("100 MiB in these tests"). The text names `/tmp`, where the runs had the file. `$TMPDIR` is left out: no run set it. |
| N3: drop the "Security grounds:" label | Accepted. The grounds are plain sentences in paragraph 2. |
| N4: compile the model line at the end, note the README mismatch | Accepted. The line in the draft is the expected one. It is checked against this council's summaries before the queue item is written, and the mismatch is in the lane summary. |
| N5: D6 row 9 wording, plain words for other tool names, no possessive on programs | Accepted. No sentence has more than two code spans and no program carries a possessive. Every number is on the proof page or in the linked logs. One statement is not there: that the file is the same on `r4.3`. It carries the blob id (`f8f1763e`, which is also in the diff header), so it can be checked from the text. |
| N6: keep non-GNU tar as the untested item, for the technical reason | Accepted. The text ties it to that reason: after a failed part the status 2 is tar's. |

## Claude Opus 5.5

| Point | Answer |
|---|---|
| B1: the last-part case reads as if there were no warning | Accepted. Sentence 2: "step 8 prints errors, exits with status 0 and keeps the complete image", followed by the five verbatim lines with the scrypt and gzip errors and the exit status. |
| N1: sentence 1 (effect first, "you", the page's title) | Accepted. |
| N2: paragraph 3 from the commit body, the cost in behaviour terms, no hash or history | Accepted. For the size see GPT B2. |
| N3: grounds with one proposition per sentence, the attacker as subject, the precondition as an inference | Accepted for the structure. For the precondition the text states the affected procedure directly instead of an estimate ("Probably few users hit this"), which is how the project writes affected systems (`security-writing.md` section 3) and what GPT asked for. |
| N4: the total only in the grounds, no counts in the table | Accepted. The total is in the grounds. The table is dropped. |
| N5: name `root.img` as the untested item, or none | Rejected. Two critics asked for GNU tar, and the reason is in the trace: with the change, the status 2 after a failed part comes from tar reading a truncated stream ("tar: Unexpected EOF in archive", `logs/10-restore.txt` lines 301 to 321), so that result depends on the tar implementation. `root.img` parts run the same commands. |
| N6: the r4.3 clause as one plain statement before the folds | Accepted. |
| N7: proof links | Accepted. README permalink in the text, log permalinks with line anchors in the folds. |
| N8: sources of the model line | Accepted. They go into the queue item's "model_line_sources". The reviewers' names are copied from the council summaries. |
| N9: table headers and cells | No longer applies. The table is dropped. |
| Agreement with decisions 2, 4, 6, 7, 8 and 9 | Noted. Nothing changes there, except that decision 8's folds now carry the commands and the links. |

## What changed in the plan

`PR-1788/PLAN.md` has a section "Choice (after round 1)" with the decisions above.
