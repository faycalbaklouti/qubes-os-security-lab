# Plan: new body of QubesOS/qubes-dist-upgrade#26 (prose step, 15 Dec 2026)

Author of the text: Claude Opus 5.5 (the writer gate moved this lane from Fable 5.2 to Opus 5.5 on 15 Dec).

## Problem

The body and title on the PR describe the earlier head 8c446065: an import in stage 3 as well, a new helper, a file-pool case "checked by hand", a kernel note from an older lab. The code lane replaced that head with one smaller commit (tree d307e4e6, 19 insertions and 2 deletions), so the text has to be written again from `PR-26/FACTS.md` and the final diff, under the 14 Dec rules: security grounds first, full traces folded, model line, `Written with AI assistance.` last.

The reader is marmarek, who does most reviews here (Frédéric Pierret reviewed some too). He judges a change by whether it works in a real upgrade, stage by stage (openQA `release_upgrade`), asks for the same check in every place, and for the simplest shell (repository guide, sections 3 and 7).

## Options

A. Commit-body style, about 80 visible words: one symptom sentence, the grounds in two sentences, "see the commit", one verification sentence and the proof link, then the folds.
B. Every V fact of FACTS.md, one clause each, in D2.1 order, about 450 visible words: symptom; grounds with all four slots and what was not shown; cause; the fix and three design reasons (a filter in lvm.conf wins, the ten rules copied from the R4.2 package, why not only the root volume group); the one behaviour change beyond the fix; a three-row before/after table; one must-keep-working sentence; the one limit with the two commands; the question about stage 3; one untested item; the proof link; the nine folds from `traces.md`.
C. B without the design reasons and the must-keep-working sentence, which move to the proof README and the folds, about 300 visible words.

## Trade-offs

- A matches the repository's sizes (contributors' PRs 22 to 54 words) but cannot carry a `sec` item's four grounds (D4.1) or the facts D2.3 requires: the behaviour change, the limit, the untested case, the open question. marmarek would have to open the proof to learn whether users with their own filter or a second pool break, which is his first question for a change to stage 5.
- B answers those questions before they are asked, at the cost of a long text in a repository whose core-team PRs are a sentence or two.
- C is shorter, but drops the lvm.conf reason, the one design decision that changes behaviour for some users, and leaves the reviewer to guess whether a second pool still imports.

## What maintainers prefer, with evidence

- Repository guide, section 6: merged PRs state the confusion and its cause (#25), why a choice was made (#22: "While not ideal, it isn't the reason to block further update."), or the failing command with its exact error (#18). No headings, no folds.
- Section 7: "Same check, every place" (#19) and "works in the real upgrade, per stage" (#15, #11). So the text names the stages that were run, says the import still happens in one place, and puts the stage 3 window to him as a question instead of guessing.
- qubes-description-quality D4.1 and D2.3: a `sec` item opens with its grounds; a PR carries the behaviour change beyond the fix, the one untested case, the limit and the proof link, each in one clause.
- MM14 ("unfiltered LLM output") and #905 (verbose descriptions): every clause has to earn its place, and the investigation story stays out.

## Choice

B, cut hard: each fact in one clause, no headings, plain paragraphs, one table (three rows: official, with the change, official `--finalize` again), the folds unchanged from `traces.md` (cut from the published logs; one per run, each with a summary), the PR's history left out (nobody has commented; the stage 3 question needs no history). The Btrfs result stays visible only as one clause of the must-keep-working sentence (FACTS fact 23). Links: the proof README at tracker commit 66aa8232 for the results, the qubes-lvm2 patch and the rule comparison for the ten rules, QSB-078 once. Trailer: `Related to QubesOS/qubes-issues#9421`, the model line, `Written with AI assistance.`

Title: no `title.txt`. The tag stays `[sec:mid]` (no record in SEC-KIND-XFAM/final; the judge of 14 Dec set it). The code lane's push.md, step 6, already sets the title to the commit subject plus the tag.

Model line: finding by Claude Opus 5.5 (EXP-U25/SUMMARY.md line 7, the lane's own statement, a kind of evidence RESUBMIT-ATTRIB accepts; attribution.json says "unknown" because it missed that line), verification by Claude Fable 5.2, Gemini 4 Neon and Claude Opus 5.5 (attribution.json plus the code lane's record), patch by Claude Fable 5.2 and Claude Opus 5.5 (the rewrite, and the commit message wording), review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 plus this text's critics, text by Claude Opus 5.5.

## Decision after round 1

B, cut as the critics asked (answers in `council-round-1-RESPONSES.md`). Sentence 1 names a compromised qube and the lasting entry; the grounds paragraph follows and says what QSB-078 counts as affected. Cause, then the fix with two reasons (a `global_filter` in `lvm.conf` is used instead; filtering keeps a second volume group) and the behaviour change on an empty devices file, named as a container result for `main`. Verification names the template and the saved disk, with a two-row table and no counts. Must-keep-working without the list of qube operations, Btrfs in two short sentences, the untested root-device case, the limit without commands, the stage 3 statement and question. Ten folds: the end of stage 3 first, then the nine from `traces.md`, each opening with links to the logs it is cut from. Trailer: the bare `QubesOS/qubes-issues#9421`, the model line with the patch split "Claude Fable 5.2 with the last wording of its commit message by Claude Opus 5.5" and the critics that gave a valid critique, then `Written with AI assistance.` Title, set by push.md step 6 and checked here: "Import LVM devices with the R4.2 default filter [sec:mid]".
