# Council FINDINGS-EXP-U66, round 1: responses (author: Claude Opus 5.5)

Round 1 was clean (45 cuts applied by GPT 6.3 Astra, reader GPT 6.3 Astra restated the lead). The cut text was applied to the tracker pages as follows; every cut and every reader point has an outcome. Because the pages changed beyond the cuts (restorations and the reader's precision points), round 2 runs on the revised text.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | DELETE "Like any newly installed template, this one is meant to be updated after the install." | Rejected, restored: it is the maintainer's framing that the brief requires ("update it like any newly deployed template") and part of the precondition of the security grounds. |
| 2 | DELETE "Nothing prompts the update, though." | Accepted. The next sentences give the evidence instead, at its tier (observed: check not started, dom0 records no pending updates; code-read: the update tools, with a sentence that it was not checked on screen). |
| 3 | REPLACE the dom0 default-settings sentence | Accepted in substance, rewritten: "so dom0 never records that updates are waiting", which is exactly what was observed (`updates-available` unset). The cut's wording had two possessives (W12) and "shows no pending updates", which is the code-read part. The old text no longer matched because "never shows" had been changed to "doesn't show" after the round started. |
| 4 | REPLACE the drop 2 grounds row | Accepted, with "the nine patches outside the kernel" kept for one term per referent (the page says "outside the kernel" elsewhere), and a pointer to the proof page for the reader's 17 versus 35 question. |
| 5, 6 | Advisory sentences "A different hash rules out ..." and "Both images show the same state ..." | Rejected: older text from the drop 2 image-check lane, not part of this change and reviewed in its own council. |
| 7 | REPLACE "Seven more findings ..." | Accepted, with "the update check that doesn't start" instead of "disabled": the check is not disabled, the service key is absent. Final: "The other seven findings make no security claim. One of them is that update check, which the same report covers." |
| 8 | DELETE the list of non-security findings in the notes lead | Accepted; the table follows directly. |
| 9 | REPLACE the release-inventory sentence | Accepted as a deletion (the reader would skip the replacement); the fact stays under "Not covered". |
| 10 | REPLACE "The update check of row 2 is why ..." | Accepted with "failed" corrected (the check doesn't fail, it doesn't start): "Row 2 is why dom0 never learns of the missing patches of row 1, so the report covers both." |
| 11 | REPLACE the first paragraph of the corrections section | Accepted, merged into one sentence because the reader would skip the cut's first sentence. |
| 12, 13, 14 | notes: host-key correction, "four more claims", clean-checks scope | Accepted as cut. |
| 15, 16 | drop 1 notes sentence about the image-only table; "53 files of that package ..." | Rejected: older text from other lanes, outside this change. |
| 17, 18, 19, 20 | hygiene and SSH pages | Accepted as cut (20 deletes "IPv6 changed." from this lane's rewritten section). |
| 21, 22, 23 | install page | Accepted as cut. |
| 24 | update-check page conclusion | Accepted as cut. |
| 25, 27, 28 | USB page | Accepted as cut. |
| 26 | DELETE "The disassembly of that kernel shows the order that the source describes." | Accepted; the next sentence was made precise ("converts the reply status" instead of "looks up the status", which could be read as the transfer lookup). |
| 29, 31, 35 | live-checks page | Accepted as cut; after 31 "Its comment" became "A comment in the patch" so the referent stays clear. |
| 30 | DELETE ", as the run records say" | Accepted, and applied to all three pages that had the phrase (the cut tool applies only the first occurrence). |
| 32, 33 | live-checks page drop 1 sentences | Accepted; the drop 1 scope statement moved to "Not covered" (see reader point 6). |
| 34 | REPLACE the failed-tries intro | Accepted with "because of the test setup" kept: the cut's "test failures" could be read as failures of the template. |
| 36 | REPLACE the lead of the URL page | Rejected: it puts `qvm-open-in-vm` into the first sentence, which style-check flags (lead names code, D2.1, T1); the current lead was written to fix exactly that warning. |
| 37, 38, 39 | URL page | Accepted as cut. |
| 40 to 45 | updates proxy page | Accepted as cut; 42 also applied to the identical sentence in the notes page. |

## Reader

- Answer 5, 17 versus 35 patches: the advisory row now links the proof page section that explains it (`syspatch` skips patches whose files the image doesn't have).
- Answer 5, "nothing prompts that update" beyond what was checked: the advisory lead and the notes lead now say what was observed (check not started, dom0 never records waiting updates) and that the update tools were only read in the dom0 code, not checked on screen.
- Answer 5, "no result depends on timing" against the install finding: fixed. The notes say that only the install finding depends on timing, with the 120-second limit, both slow virtualized hosts and the 40-second bare-metal start of drop 1; the install page says the start times are probably longer than on real hardware because of KSM.
- Answer 5, drop 1 notes "publishes findings 2 to 8 here only" against the report: fixed to "findings 3 to 8", and the report sentence says findings 1 and 2 went into the public issue.
- Answer 5, USB row: the verdict now reads "read in the unchanged source and the new kernel; not reproduced". Two older USB-page lines ("No transfer was run", "Nothing was run") were narrowed to "No run tried to hit the race", because the same page now reports a live USB test.
- Answer 6, sentences to skip: deleted "Tester drop 2 followed drop 1 by a day." (referent fixed), the release-inventory sentence, "Rows 1 to 3, 6 and 7 continue drop 1 findings." (row 4 kept as new code; the claim that the `qvm-open-in-vm` path is new in drop 2 was dropped because drop 1 may have shipped it outside its source tree), "A second run on another system challenged the findings.", "Both runs removed their qubes and the template afterwards." (both pages). The two "probably hold for drop 1" sentences hold the one case a reader would assume was tested, so each moved into "Not covered" as a single bullet. Kept: "The drop 2 logs were prepared as the drop 2 notes say.", because the tracker's publication rule requires saying how published logs were changed, and the older sentence beside it covers only the drop 1 logs.
- Answer 7, no "Testing and verification" fold: not applicable to tracker pages (that fold is for PR descriptions). The reader's follow-up, whether the workaround ran on drop 2, is answered on the advisory, which says drop 2 was not updated.
