# Round 2 responses (prose, cut and reader stages by GPT 6.3 Astra)

Result of round 2: clean (0 open reader points). Round 2 judged a patch that still carried a nesting error of this lane's own editing (the "Independent verification" bullet of the audit page repeated two sentences 20 times); the critic found it, and it was fixed before this round's other edits were applied.

## The 22 cuts

Accepted as proposed: 19. Accepted with a changed wording: 1. Rejected: 2.

| Cut | Outcome |
|---|---|
| DELETE the 20 duplicate copies under "Not covered" | done (the bullet now carries the two sentences once). |
| gdb sentence of the DMA proof -> "At about 04:17 UTC, gdb showed that all three wave 3 workers had hung: all three sat in ..." | accepted with "At about 04:17 UTC, gdb showed that all three hung wave 3 workers sat in ...", to avoid saying "all three" twice. |
| DELETE "A window-creation message that the GUI daemon rejects leaks the 88-byte record of that window." (second time) | rejected again: the first sentence of each proof page states the symptom in words, like the other nine; without it the page opens on a function name. |
| DELETE "Nothing else was changed." (second time) | rejected: it is the integrity claim about the copied logs (only the documented scrub table was applied), which the proof rules require; it stays once per page, in the Files section. |

All other cuts were applied as proposed, every occurrence (including, this time, "A clean run doesn't prove the absence of bugs." in place of the negative-evidence sentence, which the reader skimmed in both rounds, and the shorter audit-notes link sentence on the three campaign pages).

## The reader's questions (answer 5)

| Question | Change |
|---|---|
| Remove the duplicate copies under "Not covered". | Done. |
| The F5 evidence cell says the campaign's own patch was verified "the same way" as advisory 23's. | The cell now says the campaign's own patch was run on three hand-made cases and the seed suite. |
| The opening says nothing else triggered a sanitizer report, but the pages describe known bugs and suppressed checks. | The opening now says every other report of the three campaigns was a bug already in this tracker, a harness artifact or a slow input. |
| F2's scope in the summary (standalone HVMs only) differs from the proof (also any HVM before its kernel unplugs the disks). | The findings table now says both. |
| Check that the linked evidence supports each claim of reproducibility. | The "Not covered" bullet says what can be re-run from the published files and what isn't published or is a transcription; each proof page's Limits section says the same for its finding. |

A sentence deleted by a cut on the GUI agent page had carried the only mention of advisory 09; the Duplicate check section of that page and the audited-versions table of the audit page now link the advisory.

Answer 6 (skimmed sentences): the Co-authored-by sentence and "Nothing else was changed." stay once per page for the reasons given in round 1; the negative-evidence sentence was replaced as proposed; "Written with AI assistance." is required.

Answer 7: no PR fold applies; the reader's first stops (the F5 and F3 proofs) are the two pages that tell the live runs apart from the harness runs and name the patch behind each result.
