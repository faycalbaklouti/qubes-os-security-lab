# Round 1 responses (author: Claude Opus 5.5)

Result of the round: clean (reader restated the lead). Every cut and every reader point is answered below. `git diff --shortstat` of the Markdown part before the round: 8 files, 741 added lines; after: 8 files, 735 added lines (shorter).

## Cuts (critic: GPT 6.3 Astra)

| # | Cut | Outcome |
|---|---|---|
| 1 | advisory 77 "Nothing was measured on AMD hardware." | rejected: the brief allows only the one added paragraph on that page ("Change nothing else"), and the dated paragraph right after it supersedes the sentence. The line is diff context, not added text |
| 2 | audit lead "confirmed on real AMD hardware" | accepted |
| 3 | audit lead, USB sentence | accepted in part: "dom0's driver had used it" taken; "the CPU's USB controller" not taken, because the CPU has more than one USB controller and the change would bring back a second possessive (style-check W12) |
| 4 | audit lead, the independent check | accepted; the next sentence ("It also corrected four details ... below") deleted, as reader answer 6 skimmed it |
| 5 | audit "lists every host change and all eleven boot IDs" | rejected as false: boot `269868f4` is only in the xHCI stage log, not in host-changes.txt. Replaced by "The checks used the eleven boots below. Every change to the host is in host-changes.txt." |
| 6 | audit XCR0 sentence | accepted |
| 7 | audit, cause of the USB reset | accepted |
| 8, 9 | audit corrections, lazy FPU table and decode command | accepted, merged into one bullet (reader answer 6 skimmed both). The bullet stays: the brief requires the page to say where the check corrected the finder |
| 10 | audit, caveats sentence | accepted |
| 11 | cost README "the numbers are given without a conclusion beyond them" | accepted |
| 12 | cost README, the two loads that excluded zero | accepted in part: the cut's "faster with eager switching with intervals excluding zero" reads ambiguously; written as "only two loads have an interval between boots that excludes zero, and both ran faster with eager switching" |
| 13 | cost README, Welch interval | accepted |
| 14 | cost README, independent check opening | accepted |
| 15 | cost README, exact quantiles | accepted with "between boots" restored: the recomputation covered the intervals between boots, not the pooled ones |
| 16 | cost README, wake512 run 5 | accepted |
| 17 | lazy README, three and two boots | accepted |
| 18 | lazy README, "This run used ..." | accepted with "real" restored: the sentence contrasts this run with the nested re-check's spoofed AMD identity; the possessive "records' probes" kept as "the probes of both earlier records" (W12) |
| 19 | lazy README, what the probes read | accepted |
| 20 | lazy README, independent check opening | accepted |
| 21 | lazy README, "It also found two errors, now fixed." | accepted and merged with the next sentence (reader answer 6 skimmed it on its own) |
| 22 | xHCI README, first sentence | accepted |
| 23 | xHCI README, threat-model sentence | accepted |
| 24 | xHCI README, cause unknown | accepted |
| 25 | xHCI README, BMC devices | accepted |
| 26 | xHCI README, independent check opening | accepted |
| 27 | xHCI README, "The draft said they were removed." | accepted in part: "they" taken; "the first write-up" kept, the term used twice before in the same paragraph (W9, one term per referent) |
| 28 | svm-npt README, "The same XTF test ran in the emulator." | rejected: it changes the claim. The sentence says the bare-metal run used the emulator record's test unchanged, which is about where the test comes from |
| 29 | EXP-U68 README, "This verifies a known vulnerability." | accepted |
| 30 | EXP-U68 README, what changed in the logs | accepted |
| 31 | msix README, first sentence | accepted with "the Xen Project" for "Xen", the name used everywhere else in the tracker |
| 32 | msix README, crash message | accepted |
| 33 | msix README, last two lines | accepted |
| 34 | "every host change and its boot_id" | rejected: the phrase is in all five READMEs and the cut applies to one; the shorter form is less clear ("its boot_id" of a change) |

## Reader answer 5 (what to check before merging)

- "Why does the overview say Xen passed the XTF suite ...": fixed. The lead now says "The upstream XTF suite found no failure in Xen 4.19.6-9", and the table keeps "no failure in 132 runs".
- "What scoring rule makes 17 or 20 correct bits out of 64 near chance?": fixed. The decoder marks slots without a read as unknown (12 and 7 in those runs), and its chance probability is 0.9999. The lazy README now says "only 17 or 20 of 64 bits, no better than guessing".
- "A confidence interval containing zero doesn't establish that there's no slowdown": fixed. The audit page and the cost README now state what the intervals still allow (up to 2.7% for a dom0 qrexec call, 2.3% for the hypercall loops, 1.9% for a 1 GiB transfer, from cost.json), and the claim stays "no load slower beyond the spread between boots".
- "Does the MSI-X summary distinguish the observed bare-metal restarts from the specific crash diagnosed only in the earlier nested runs?": fixed in the audit table ("the fault itself was captured only in the earlier nested runs"). The msix README already says so in its race section.
- "Do the linked records and logs support the numbers, and have the published logs been checked for identifying information?": yes, see SUMMARY.md (my recomputations from the raw logs and the scrub scan of all 1,223 files). No text change.

## Reader answer 6 (sentences skimmed)

- Audit lead, the independent check sentence: kept. It states that every result was confirmed by another family, a fact the page relies on.
- "It also corrected four details ...": deleted.
- The two lazy FPU correction sentences: merged into one bullet; kept because the brief requires the page to say where the check corrected the finder.
- The two SSH audit-record sentences of the audit page: shortened to one bullet of two short sentences; kept for the same reason.
- "Each record lists what else it didn't cover on this host.": deleted.
- "It also found two errors, now fixed.": merged into the sentence naming the two errors.
- "The draft said they were removed.": kept as "The first write-up said they were removed."; it is the correction the brief asks the page to state.
- "The test qubes (domains) and lab paths had other names on the host." (three READMEs): kept. They tell a reader that the logs were scrubbed and how, which matters on a proof page; their wording is the finder's.
- The model lines and AI disclosure sentences: kept, required.

Answer 7 (no Testing and verification fold): not applicable; these are tracker pages, not PR bodies.
