# Round 1 responses (prose, cut and reader stages by GPT 6.3 Astra)

Result of round 1: clean (0 open reader points) on the cut version of the patch. The cuts and the reader's questions were applied to the pages as follows; round 2 judges the final text.

## The 56 cuts

Accepted as proposed: 49. Accepted with a changed wording: 3. Rejected: 4.

| Cut | Outcome |
|---|---|
| "The fix was written and tested by the audit alone; no second party has reviewed it." -> "Only the audit team wrote and tested the fix..." | accepted with "Only this audit wrote and tested the fix. Nobody independently reviewed it.": there is no team, the audit is one person's automated project. |
| "It then sends the 4 bytes ... and takes a branch on them." -> "... as `MSG_MAP`'s `override_redirect` field ..." | accepted with "as the `override_redirect` field of `MSG_MAP`": no possessive on an identifier (W12). |
| "Three bugs without security impact came out of it:" -> "Three bugs had no security impact:" | accepted with "It found three bugs, none with security impact:": the proposed text could read as if other bugs had an impact. |
| DELETE ": what ran and what it found" (three campaign titles) | rejected: the sibling page of the 14 December round carries the same title form, and the three pages should sort and read alike next to it. |
| "A limited campaign that finds nothing is negative evidence, not proof." -> "A clean run doesn't prove safety." | rejected: the sibling pages use the same sentence, and "negative evidence" keeps the point that a clean campaign is still evidence. |
| upstream-tests README header sentence rewrite | rejected: that file is the campaign's own lab note, published as written; this lane edits only its own pages. |
| DELETE "A window-creation message that the GUI daemon rejects leaks the 88-byte record of that window." | rejected: without it the page's first sentence names a function, which the lead rule forbids (and the style check flags). |

All other cuts were applied exactly as proposed, every occurrence (the Co-authored-by sentence appears on five pages; it was shortened to one sentence that keeps the instruction to drop the trailer, since the user called that trailer useless).

## The reader's questions (answer 5)

| Question | Change |
|---|---|
| The overview said nothing ran over a real vchan, but F3's live runs did. | "Not covered" now says the GUI runs used Xvfb and a harness in place of a dom0 display and a vchan, and that only F3 ran on a live system over real qrexec connections. |
| The overview said both GUI patches pass "the same cases" while the corrections table says only advisory 23's patch ran on all 22 artifacts. | F5's detail now says the campaign's patch passes the three hand-made cases and the seed suite and wasn't run on the 22 artifacts. |
| The QEMU campaign page said 5 default-device assertions, the overview 4 reports and 5 inputs. | The campaign page now says 5 saved inputs (4 logged assertions) in both places; the overview's clean section says the same. |
| Does "seven bugs" mean seven findings? | The overview now says seven findings: five new bugs (F2 is two related bugs in one file), two new effects of a known bug (F5), and a defect in an upstream test harness (F4). |
| Can a reader reproduce the results from the published files? | "Not covered" now says what can be re-run (the qtest scripts, the verification scripts with hex-dumped inputs, the dom0 reproducer, the patches), and what isn't published (corpora, the GUI worker logs, binary artifacts) or is a transcription (F3's qube-side logs). |

## Sentences the reader would skip (answer 6)

| Sentence | Outcome |
|---|---|
| "The [audit notes] give the context." (seven proof pages) | deleted; the link moved into the sentence that states the verdict ("stays in this repository as `bug:low` ([audit notes])"). |
| "The [audit notes] list the results of the whole round." (three campaign pages) | replaced by "The verdicts of all seven findings of the round are on the [audit notes] page.", which says what the link holds. |
| "A limited campaign that finds nothing is negative evidence, not proof." | kept, see the rejected cut above. |
| "One 20-second H3 smoke run used core 7." | deleted. |
| "And a replay run with a wrong script path left 12 idle QEMU processes ..." | deleted. |
| The Co-authored-by sentences | kept as one short sentence per page: anyone taking a patch needs to know the trailer is an artifact of the export tool. |
| "Nothing else was changed." | kept: it is the integrity claim about the copied logs (only the documented scrub table was applied), which the proof rules require. |

Answer 7 (no "Testing and verification" fold): not applicable to tracker pages, which aren't PR descriptions. What the reader wanted from such a fold, the live runs told apart from the harness runs and the patch behind each result, is in the Evidence column of the findings table, in F3's results section and in F5's two result tables.

Also applied after the round: semicolons that joined two full sentences in prose were split into sentences (91 places), one W5 word was removed, and the `Models used:` lines keep their checker-required form.
