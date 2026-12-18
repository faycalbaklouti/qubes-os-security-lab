# Round 2 responses (author: Claude Opus 5.5)

Result of the round: clean (the reader restated the lead). Every cut and every reader point is answered below.

## A rule I had missed in round 1

The lane brief says of the proof folders: "Check each README against its raw logs, fix what's wrong ... Keep every other line byte for byte." In round 1 I accepted cuts that reworded lines the finder wrote and that weren't wrong (round-1 cuts 11, 12, 13, 17, 18, 19, 22, 24, 25, 29, 30, 31, 32, 33, and my own reworded cost sentences). I rebuilt each proof README from the finder's file and applied only the fixes, the new "Independent check" sections, the models lines and the one cross-link in EXP-U68's page. So every cut below that touches a finder-written line is rejected for that reason. Cuts on text I wrote are taken.

Line counts against the finder's files after the rebuild (`diff`, removed/added): lazy FPU 3/7, cost 1/7, USB qube 3/8, SVM/NPT 3/3, MSI-X 1/1, EXP-U68 1/3.

## Cuts (critic: GPT 6.3 Astra)

| # | Cut | Outcome |
|---|---|---|
| 1 | audit "The checks spanned eleven boots. host-changes.txt lists every host change." | accepted |
| 2 | audit "With three stock and two eager boots, these intervals still allow" | superseded: the sentence was wrong (see reader point 2) and is rewritten as two sentences, "these intervals are wide. They still allow a slowdown of up to 4.9% ... and up to 2.7% ..." |
| 3 | audit "Both times dom0's USB driver had used the controller earlier that boot." | accepted |
| 4 | audit "A host reset is a denial of service, which Qubes OS excludes from security issues." | accepted; the next sentence now says "so this bug stays", because "it" lost its antecedent |
| 5 | audit, cost caveats | accepted in part: the paragraph now opens "It also added two caveats to the cost record", because the section was restructured (see reader answer 6) |
| 6 | cost README "Eager switching removes the" | rejected: finder-written line, not wrong (brief) |
| 7 | cost README "The same Qubes OS 4.3.2 host ran Xen 4.19.6-9 with and without the option." | rejected: finder-written line (brief) |
| 8 | cost README, check opening merged | accepted, with "statistics" kept before "script" so the reader knows which script |
| 9 | lazy README "were repeated on two more default boots" | rejected: finder-written line (brief) |
| 10 | lazy README "Register contents." | rejected: finder-written line (brief) |
| 11 | USB README "Both times dom0's USB driver had used that controller earlier that boot." | rejected: finder-written line (brief) |
| 12 | USB README "The last logs before the second reset show" | rejected: finder-written line (brief) |
| 13 | USB README "The check on 18 December 2026 confirmed the reliability verdict and corrected two points." | accepted |
| 14 | SVM/NPT README "The 4.19.6-7 hypervisor, booted once" | rejected: finder-written line (brief) |
| 15 | SVM/NPT README "Only HVM guests have Viridian." | rejected: finder-written line, and the cut drops which tests need Viridian |
| 16 | "The BMC logged only clock syncs" | rejected: finder-written line in both READMEs (brief) |
| 17 | MSI-X README DELETE "Here it was dom0." | rejected: finder-written line (brief) |
| 18 | "every host change for these tests and the boot_id of each boot" | rejected: finder-written line in all five READMEs (brief) |

## Reader answer 5 (what to check before merging)

- "Remove or qualify 'Nothing was measured on AMD hardware.'": the brief allows only the new paragraph on advisory 77 ("Change nothing else on that page"). The new paragraph now opens "That changed on 17 December 2026:", so the two sentences read in order. The stale lines elsewhere on that page (the Security grounds sentence, "The cost on a CPU that switches lazily by default wasn't measured", and two items of "What was not tested") go to the documentation lanes as a follow-up in SUMMARY.md.
- "Five boots still leave room for a 2.7% slowdown on one workload": the 2.7% figure in my text was not the widest interval. Recomputed from cost.json for all 19 rows of the cost table: the worst case the intervals allow is 4.9% (the 99th percentile of the ping-pong on one CPU), then 4.6% (wakeups next to the AVX-512 loop), 2.7% (qrexec call from dom0). The audit page now gives 4.9% and 2.7%. The cost README no longer carries my added sentence (finder text kept as written); its table shows every interval. The conclusion stays specific to this host: "On that host" in advisory 77, and the audit page is about this host only.
- "Explain the XTF result in the overview": the findings table cell now reads "no failure in 132 runs: 76 passed, 27 skipped, 28 can't run on this build, 1 error (no grant table v2)".
- "Distinguish the observed MSI-X host restarts from the fault captured only in the nested tests": the lead now says "also showed on bare metal. The one that crashes the host restarted it in both runs on this host, but its crash message wasn't captured." In the MSI-X README the finder's "also show on bare metal" is back (round 1 had changed it to the stronger "reproduced").
- "Clarify the emulator record's statement that the runs used signed RPMs": not changed. All the RPMs are signed; the version table of that page says which signatures were checked (R4.3 against the release key) and which wasn't (R4.4, key not on keys.qubes-os.org). The sentence isn't wrong, and it is EXP-U68's line (brief).
- "Check the proof links, raw totals and log redactions": done, see SUMMARY.md (render --check, totals recomputed from the raw logs, scrub scan of all files).

## Reader answer 6 (sentences skimmed)

- Audit lead, the independent check sentence: moved out of the lead into the renamed section "The independent check", where it introduces the corrections. The lead now holds only results.
- The correction bullets and "The record had said they were removed.", "It also found two errors, both fixed.", "The first write-up said they were removed.": kept. The brief requires the pages to say where the check corrected the finder.
- "The test qubes (domains) and lab paths had other names on the host.": finder-written lines; kept (brief), and they tell the reader how the logs were scrubbed.
- Setup and boot tables, the hardware list, the model credits: kept; the brief asks for the boots, the hardware list and per-step models.

Answer 7: not applicable (tracker pages, not a PR).
