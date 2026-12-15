# FINDINGS-EXP-U47, round 1 responses (prose)

Revision author: anthropic/claude-opus-5-5 (most changes on 15 Dec 09:45-10:43 UTC, finished on 15 Dec 11:00-11:40 UTC). Fable 5.2 and Fable 5.1 read and fact-checked in earlier attempts but wrote no page text (transcripts: every write or edit of the four pages is an Opus 5.5 tool call).

Pages: `docs/audits/exp-u47-2026-12-14.md` and the READMEs of `proofs/qemu-project__qemu__ide-trim-reset-abort/`, `proofs/qemu-project__qemu__lsi53c895a-unplug-uaf/`, `proofs/QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-14/`.

Size against the round-1 input (`git diff --no-index --shortstat`, words):

| Page | Change | Words |
|---|---|---|
| audit notes | 50 insertions, 44 deletions | 2096 -> 2344 |
| fuzzing campaign | 35 insertions, 24 deletions | 995 -> 1243 |
| IDE proof | 31 insertions, 21 deletions | 1588 -> 1794 |
| LSI proof | 25 insertions, 21 deletions | 1603 -> 1836 |

Reason for the growth: every added sentence answers a round-1 point that asked for a caveat or a missing fact (failed build log, build-tag table, unpublished DMA-helper patches, advisory 30's earlier unit test, 0019 trade-off, reachability on the audit page, the use-after-free limit). Nothing was added that no point asked for, apart from the four changes at the end.

Every fact below was re-checked against the files in the proof folders on 15 Dec (matrix, SHA-256 list, replays, gdb logs, sanitizer reports, test TAP output, live logs, campaign rows, spot-check log, fix diff of the patch 0005 proof).

## Gemini 4 Neon, blocking

1. Campaign page says all five wave-1 crashes were the TRIM abort. Accepted. The lead says the 9.0.2 hard-disk job logged five aborts; the "What ran" row says "5 aborts on 9.0.2 (see below)"; a paragraph says each left only an `ABRT` line with no assertion text, none of the saved inputs crashes alone, `campaign-stats.md` labels them as the TRIM abort but the logs can't confirm it for each one, and gives the seeded reruns (new abort; with the fix, seed 404 shows the earlier known bug). Evidence: `wave1/r43f2-ide-hd/fuzz.log` (5 `ABRT` lines, 0 `Assertion` lines), `fuzzer/crash-*.on-*.txt` (0 reports on every build), `fuzzer/fuzz-replay.txt`, `fuzzer/gdb-fixed-r43f2.log`.
2. Failed `build-r43f2.out` presented as the 9.0.2 build log; `build-main2.out` omitted. Accepted. Campaign Limits: the log of the 9.0.2 fuzz binary wasn't kept, `build-r43f2.out` is an earlier attempt that failed to compile, `build-main2.out` lists patch 0005 but no step that applies the fix, and the published `harness/build.sh` (line 59 applies it) changed after these builds. The Files row says `build-r43f2.out` is the failed attempt. The audit page says no completed build defines `CONFIG_STUBDOM`, and its claims table says the same as the campaign page.
3. Patch 0005 offset description wrong. Accepted. The paragraph now states the general effect: for an access that doesn't start at the beginning of a 4-byte word, the loop takes the mask from the start of the word instead of from the accessed byte, so it can skip a declared register or save back bytes of no declared register. It links `xen_pt-patch0005-fix.diff`, which adds `emul_mask >>= (addr & 3) << 3` before the loop, and says the effect comes from source review and wasn't tested on its own.
4. Advisory 30 did more than source review. Accepted. Both pages say advisory 30's earlier test ran the 9.0.2 controller code in a unit test with stand-ins for the rest of QEMU, before and after `11326c`, with the link to `asan-11326c-lsi53c895a.log`, and that the runs here use complete QEMU builds of all three trees.
5. Sanitizer flags, `run.sh` mode, firmware path. Accepted. Setup tables: `--enable-asan --enable-ubsan` on master and 11.1.3, `--enable-sanitizers` on 9.0.2 (as in `build-r43.out`). The LSI command is `sh reproducer/run.sh ...`; the text says the script passes no other options to QEMU, so the binary in its build directory finds its firmware. The IDE page adds `-L <build>/pc-bios`.
6. `main2q` called plain 11.1.3; DMA-helper patches not disclosed. Accepted. The IDE first-tests paragraph names the 11.1.3 build that carries the two DMA-helper patches and the LSI prototype fix, and says all 19 tests pass on that build. The campaign page has a build-tag table and says the two DMA-helper patches come from the 13 December round, aren't upstream and aren't in the folder, so `harness/build.sh` can't run from the folder alone.
7. `expu47` in visible text; inaccurate scrub note. Accepted. The harness files are `audit_*` in the proof folder. A scan of all 307 new files finds no lane ID (apart from the page path the brief fixes), internal path, lab host name, IP address, instance ID, machine ID or credential; the two 32-hex strings left are the public build-host names in the kernel version banners. The footers say what was replaced, and the campaign footer says the replacement also renamed the harness files and the labelled functions and variables.
8. "Corrections" section and model-family narration. Partly accepted, partly rejected. Accepted: "model family" and "Where it corrected the first run" are gone; the second pass is described by what it did; the section is now "Claims that didn't hold up", introduced as claims from the first pass's working notes, which aren't published, that the logs and upstream records don't support. Rejected: deleting the section. The lane brief requires it ("Every finding goes in: ... downgraded and refuted claims (with the reason)"; "where the verifier corrected the finder, the verifier's verdict wins and the page says so"), and AGENTS.md section 3 asks to "preserve explicit retractions where independent evidence contradicts a claim". The editing-diary rule (AGENTS.md rule 4) is about a post narrating its own revisions. This table reports audit results: claims that were tested and failed, each with what the logs show, so a reader who meets one of them in a lane note can check it.
9. Bold-headed bullets and bold lead-ins. Accepted. The audit page uses `###` headings and plain paragraphs, the campaign Limits list has plain bullets that start with a sentence, and the IDE page's lead-ins became `###` subheadings.

## Gemini 4 Neon, non-blocking

1. PGP check claimed, SHA-512 logged. Accepted: "SHA-512 checked against `qubes-vmm-xen-stubdom-linux`" (`source-spotcheck.log` lines 5-6).
2. Diagnostic bound and its logs. Accepted: "bounded the extra drains by the total TRIM buffer length in sectors plus the number of entries", with the diagnostic logs linked and listed in the Files row.
3. Clean-table row resting on the unpublished round; `smoke/` description. Accepted: "(not published yet)" and "clean, not re-checked"; "15 short smoke runs before the campaign, at least one per target".
4. Openings (T1, T6, S1). Accepted for the openings: the audit page starts with the results, the LSI and campaign pages with a main clause. Kept: the one-line pointer "The audit notes cover the whole audit." on each proof page. It is a link back to the overview, not the text describing itself, and each proof page needs that one way back.
5. W3, W7, W8, W11, W12. Accepted where still present: the light verb is gone, "several passes" is now "passes of up to that size" after the 4 KiB bounce buffer, the campaign Limits sentences name at most two identifiers, the footers name two example names instead of three, and possessives on things are recast ("of this tracker", "the upstream test"). "the qube's" stays (W12 allows a possessive on an owner like a qube).
6. S2, S3, S6, S11. Accepted where present. The style check now reports no S2, S3 or S11 warning; the one S6 warning per page is the `Models used:` line, which is one required disclosure sentence.
7. Cross-references. Accepted: `11326d` is linked; the LSI page reconciles advisory 30's MEDIUM and HIGH ratings with `bug:low`; `trim-1prd-control` is listed; the `live/` row says which log holds the device-model command lines.

## Gemini 4 Carbon, blocking

1. Same as Neon blocking 8: partly accepted (narration removed, "first run only" is now "not re-checked", the second pass is described by its actions), section kept for the reason given there. No first-pass claim was posted publicly as far as this lane can see: the tracker's public `ops/completion-2026-12-12/STATUS.md` lists only the lane titles, and the judge queue has no item from either lane. This lane has no access to the status room, so Matrix notes weren't checked; SUMMARY.md says so.
2. Same as Neon blocking 2: accepted.

## Gemini 4 Carbon, non-blocking

1. "Nothing outside that emulator was affected." Accepted: the IDE page says the runs had no Xen and that, under the Qubes design, the abort takes down only the device model of that qube.
2. "five IDE inputs, all of them the abort". Accepted (Neon blocking 1).
3. Patch 0005 row points to #11403. Accepted: "known defects: qubes-issues#11403; the extra effect: this page", and the effect is marked as source review, not tested on its own.
4. IDE on 11.1.3 both clean and untriaged. Accepted: separate rows for the campaign jobs (clean) and the seeded reruns (untriaged).
5. W9, "first round", "first run", "first runs". Accepted: "the 13 December round" for the earlier round, "first pass" and "second pass" for this audit, "the first tests" for `first-runs/`.
6. Facts only the unpublished round holds. Accepted: the audit page says the round's results aren't in the tracker yet, so facts quoted from it can't be checked here; the campaign page says "According to that round, whose logs aren't published yet".
7. Patch 0019 guidance. Accepted: the audit lead gives the trade-off (the deadlock needs only a reset during a TRIM of several ranges, per the 0019 commit message; the abort also needs TRIM buffers without RAM behind them, and drivers keep DMA buffers in RAM; both stay in the qube's own stubdomain) and the advice "`0019` should stay in the series". A pointer from advisory 46 is outside this patch (existing page); SUMMARY.md lists it for the documentation lanes, with the stale "not backported" line of advisory 46.
8. Advisory 30 MEDIUM and HIGH against `bug:low`. Accepted: both pages say the ratings predate these runs, that code execution inside the stubdomain can't be ruled out for a use-after-free but that stubdomain serves only the qube that attacks it, and that nothing in the runs reaches beyond it. Editing advisory 30 is outside this patch; SUMMARY.md lists it.
9. IDE reachability missing on the audit page. Accepted: "Only an HVM that keeps an emulated IDE disk after boot can reach the bug, for example one that boots its own kernel."
10. Counts of test cases and runs. Accepted: "in all 3 runs", "the 3 cases of the LSI fuzz regression test, the 6 CD-ROM boot cases and the 10 disk geometry cases" (TAP plans 1..3, 1..6, 1..10).
11. LSI "How to reproduce" doesn't name the tree. Accepted: it builds from master and says "On 9.0.2 as shipped, use one of those two, because the eject trace is clean there."
12. "As shipped". Accepted: defined once on each page.
13. "11.1.3" in the IDE first-tests paragraph. Accepted (Neon blocking 6).
14. Internal vocabulary. Accepted: "it hasn't been reviewed as a patch"; the column is "Kind of evidence"; `campaign-stats.md` is titled "audit campaign statistics" and its last line says "all trim-reset" after the scrub.
15. S1 and T1 openings. Accepted.
16. "as far as was shown". Accepted: "In every run, both bugs only made QEMU itself fail."
17. "Fuzzing held up". Accepted: "No fuzzing job found a problem in PCI passthrough over 10.7 job-hours, or in the Xen platform device over 5.8 job-hours."
18. Possessives on abstract nouns. Accepted: recast.
19. Audit sections duplicate the proof leads (qubes-doc #1676, #1712). Partly accepted: each audit section keeps one short paragraph with the result, where it is reachable and the link; mechanism, tables and logs are only in the proofs. The audit page is the one page that answers "what did this audit find" per result, as the brief requires, so it keeps the essential fact and doesn't shrink to a bare link.
20. `Models used:` lines vague and S6. Accepted: each line now names the steps and the models that did them, from the transcripts. The finder's nine Claude Fable 5.2 turns were all errors with no output, so Fable is dropped from the finding credit; Fable 5.2's fact checks for this text are named; the council critics are named as the review. Commas replace the semicolons, as in the skill's template. The S6 warning stays because the line is one required disclosure sentence.
21. LSI live-check sentence reads as a live observation. Accepted: "In QEMU, that disk unplug also removes the LSI controller. The live check didn't observe this. It follows from the QEMU source and from the second route of the fuzz binary ..."

CHOICE (both critics: n/a). Carbon's note on keeping both prototype fixes unpublished: agreed; the pages give the plain reason.

## Changes in this revision that no point asked for

- LSI page and audit page: "Code execution inside the stubdomain can't be ruled out for a use-after-free, but that stubdomain serves only the qube that attacks it." This states the worst case in the form of D4.3 ("cannot be ruled out") and makes the `bug:low` reasoning explicit instead of resting on "the runs show only QEMU failing".
- LSI and IDE pages: each excerpt names its source log (`first-runs/master-unmodified.txt`, `first-runs/trim-srst.masterplain.run1.txt`); every excerpt line was matched against that file.
- Audit page: the patch 0006 and 0007 sentence links the source spot check, which holds the `XENFEAT_dm_msix_all_writes` reason; patch 0006 in `qubes-vmm-xen-stubdom-linux` opens `/dev/mem` only when that feature is missing.
- Audit lead: patch `0019` is linked where the trade-off is stated.
