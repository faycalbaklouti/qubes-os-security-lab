# FINDINGS-EXP-U47, round 2 responses (prose)

Revision author: anthropic/claude-opus-5-5 (attempt 4, 15 Dec 11:34-11:50 UTC, after the Astra and Neon answers arrived; finished in attempt 6 from 13:10 UTC on 15 Dec, through the ai-gateway-anthropic route). No Gemini model wrote any page text.

State of this round: `council.py` was stopped when attempt 4's session ended (11:54 UTC), before Gemini 4 Carbon finished and before it wrote `SUMMARY.md`. Two critiques are complete and valid: openai/gpt-6.3-astra (blocks submission) and ai-gateway/gemini/gemini-4-neon (blocks submission). anthropic/claude-fable-5-2 returned only its routing line (166 bytes, no review), so it counts as not done. The round is treated as blocking; round 3 judges the revision below.

Size against the round-2 input (`git diff --no-index --shortstat`, visible words):

| Page | Change | Words |
|---|---|---|
| audit notes | 19 insertions, 18 deletions | 2343 -> 2482 |
| IDE proof | 8 insertions, 8 deletions | 1799 -> 1851 |
| LSI proof | 11 insertions, 11 deletions | 1835 -> 1980 |
| fuzzing campaign | 23 insertions, 21 deletions | 1242 -> 1384 |

Reason for the growth: the points below asked for missing qualifiers (advisory 30's HIGH case and why the priority differs, the combined fixes in the matrix builds, where the `xen_pt` evidence comes from, three starts in the live check, the five-abort correction). Two rows of the claims table were removed.

Every fact named below was re-checked in this session against the files in the checkout (`/srv/lanes/FINDINGS-EXP-U47/tracker`), the finder's and verifier's lane files, and upstream QEMU (GitLab tag API; raw `hw/i386/xen/xen_platform.c` at v9.0.2, v11.1.3 and `20c0565dea`).

## GPT 6.3 Astra, blocking

1. "Tracker patch `0019` changes only IDE code." Accepted, fixed in both matrix paragraphs. `0019` touches nine files (block backend, block export, mirror, NBD server, qemu-io, a unit test, two block headers and `hw/ide/core.c`), none of them the LSI controller. `11326c` and the LSI prototype touch only `hw/scsi/lsi53c895a.c`, the IDE prototype only `hw/ide/core.c` (`grep '^diff --git'` on each). The LSI page now says: each fix build carries both fixes, each reverted build drops both and is byte-identical to the tree built without them, the 9.0.2 builds other than the shipped one carry `0019`, and neither `0019` nor the IDE prototype touches the LSI code because `0019` changes the IDE emulation and the block layer. The IDE page says the same from its side. The row labels stay short; the sentence right under each table names the combination (`matrix-70runs.txt`: `master-patched` is clean on the 40-entry IDE trace and on all three LSI traces, so one build carries both fixes).
2. Advisory 30's HIGH rating for a Qubes configuration. Accepted. Advisory 30 line 8: "MEDIUM on Qubes OS 4.3.2 (QSTUB-02 is HIGH upstream in QEMU & on non-unplugged kernel='' HVMs with RO/SCSI disks)". Both pages now name that case in plain words (HVMs that boot their own kernel, have a read-only or SCSI disk and don't unplug the emulated disks) and give the reason the tracker priority differs even there: advisory 30 counts stubdomain memory corruption as the first step of an attack on Xen or dom0 (its line 25, "Stage 1"), but neither it nor these runs show a second step, and the stubdomain serves only the qube that attacks it. Severity (advisory) and the `bug:low` tag are named as separate things.
3. Missing logs used to prove non-execution. Accepted; attempt 4 had already rewritten the campaign Limits and the audit row. The `xen_pt` teardown statement now rests on `harness/targets.sh`: the three `xenpt-*` targets list only `xen-pci-passthrough` in their object set, so no input could reach an unplug register. The LSI bullet says only what the kept wave 1 log shows (`acpi_pcihp_eject_slot`, `pci_qdev_unrealize`, `lsi_scsi_exit` in its `NEW_FUNC` lines) and that none of the four jobs reported a crash (`campaign-stats.md`, crash column 0). No sentence says what the missing wave 2 and 3 runs did or didn't execute.
4. "`master` ... unmodified". Accepted (attempt 4). The tag table says "no fixes" and its intro says every build made by `harness/build.sh` carries the test-only harness changes (`build-master.out` line 8 shows the harness patch). `masterplain` is "upstream master without the harness": `harness/build.sh` builds only `r43`, `r43f2`, `main2`, `main2q`, `master` and `masterfix` (its two `case` lines), and the finder recorded `masterplain` as unmodified.
5. "all trim-reset" in `campaign-stats.md`. Partly accepted. The correction now stands in three places a reader meets: the paragraph that links `campaign-stats.md`, the Files row for it, and a new row of the audit page's claims table. Rejected: editing `campaign-stats.md` itself. Every file copied into the proof folders is kept byte for byte apart from the name scrub (the lane brief's rule, and what the scrub footers promise), so a correction inside the copy would break that promise; the README sentence beside the link does the same job.
6. "Most qubes don't have the controller after boot" and "the result would only show the qube's own stubdomain failing". Accepted. Attempt 4 removed both sentences. This session also split the live observation from the source inference on both pages: the live check saw the default kernel ask QEMU to unplug the emulated disks; "According to the QEMU source, that unplug also removes the controller." The audit page now states the reach condition instead of a prevalence ("A qube can reach the bug only while its device model has the controller and its kernel hasn't unplugged it") and reports the two live command lines.
7. Fact-check credits. Accepted. The transcripts settle it: in attempt 1 Claude Fable 5.2 ran 36 tool calls that grep logs, hashes and the matrix, and Claude Opus 5.5 ran 39 and made every page edit; in attempt 3 Claude Fable 5.1 made 17 tool calls that only read pages, skills and critiques and wrote nothing, so it stays out of the credits (failed or empty work isn't credited). Every `Models used:` line now ends "review of this text by Gemini 4 Neon, Gemini 4 Carbon, GPT 6.3 Astra and, as a fallback, Claude Opus 5.5, text by Claude Opus 5.5, fact checks by Claude Fable 5.2 and Claude Opus 5.5." Claude Opus 5.5 is in the review list because the round-1 Carbon critique was partly answered by it as the refusal fallback (`round-1/SUMMARY.md`: "actual: gemini/gemini-4-carbon, gemini/gemini-4-neon, claude-opus-5-5"). The finder's nine Claude Fable 5.2 turns were re-counted on the old lane host: all nine ended in errors with no tool call or text, so Fable stays out of the finding credits.

## GPT 6.3 Astra, non-blocking

1. "In every run, both bugs only made QEMU itself fail." Accepted (attempt 4): "In the runs where the bugs showed, only QEMU itself failed."
2. "one new upstream QEMU bug". Accepted: the lead says "an IDE abort in upstream QEMU", and the results row says "(no earlier report found)". The finding section keeps the search sentence.
3. "A second pass, run separately from the first". Accepted (attempt 4): "A separate verification pass rebuilt the ten builds and re-ran every reproducer." The claims table stays (see Neon non-blocking 1).
4. "Two leads are open and neither was checked." Accepted (attempt 4): "There are two possible causes, and neither was checked."
5. "confirms each row" and the MSI-X read condition. Accepted: "The verification pass checked each row against the source", and the MSI-X row keeps the spot check's condition ("reads past the table (the PBA) return all ones while the stubdomain has no `/dev/mem` mapping"; spot check line 23: "PBA reads return 0xFFFFFFFF when phys_iomem_base == NULL").
6. "one row per job". Accepted (attempt 4): "`campaign-stats.md` has 20 rows for the 24 job runs: a row of a job that ran in two waves adds up both runs." Checked: 8 rows in wave 1, 12 in waves 2 and 3, four of them with "2" in the waves column.
7. "so the script changed after these builds". Accepted (attempt 4): "The published `harness/build.sh` has a step that applies the fix, which the completed build log doesn't show."
8. "the line that shows no tests". Accepted (attempt 4): "the two lines that show no tests come from first starts that failed".
9. Unlinked wildcard of the diagnostic logs. Accepted (attempt 4): the three logs are linked one by one.
10. "Without a sanitizer the bug usually shows no symptom." Accepted (attempt 4): removed.
11. "The audit notes cover the whole audit." Accepted (attempt 4): "The audit notes list the other results of the audit."
12. Remaining round-1 decisions. Agreed; nothing to change.

CHOICE (keep the corrections table and short audit summaries, keep the prototypes unpublished): agreed.

## Gemini 4 Neon, blocking

1. NIC unplug said to be unreached. Accepted (attempt 4), re-checked here: `wave1/r43f2-xenplat/fuzz.log` has `NEW_FUNC` lines for `unplug_nic`, `del_nic_peer`, `qemu_del_nic` and `pci_rtl8139_uninit`, and `platform_mmio_read` but no `platform_mmio_write`. The campaign Limits say the NIC unplug path was reached and only the MMIO write handler isn't shown; the audit row and the "Not covered" list name only the MMIO writes. The handler is a `DPRINTF` that compiles to nothing unless `DEBUG_PLATFORM` is defined, in all three trees (lines 506-512 of `xen_platform.c` at v9.0.2, v11.1.3 and `20c0565dea`).
2. `0019` "only IDE code". Accepted; same change as Astra blocking 1.
3. `xen_pt` teardown argued from absent coverage lines. Accepted; same change as Astra blocking 3, plus the Limits bullet now says the only kept `xen_pt` logs are the short smoke runs (`smoke/*/xenpt-*/smoke.log`).

## Gemini 4 Neon, non-blocking

1. The claims table and its framing. Partly accepted. The introduction no longer mentions unpublished working notes (attempt 4: "The claims below came up during this audit and don't hold up against the logs or the upstream records."). Each row was checked against the finder's own files, and two rows that no one had claimed were removed: "The IDE abort affects the R4.3.2 stubdomain QEMU" (the finder's `report.md` line 36 says R4.3.2 as shipped is "not affected") and "No upstream report of the LSI bug exists" (neither the finder nor advisory 30 says so; the LSI page's Upstream section reports that earlier work missed #3777). One row was added for an error in a published file: the five aborts that `campaign-stats.md` calls the TRIM abort. Two rows were reworded to the finder's actual claims: the dynamic ACPI-eject test and the `xen_pt` fuzzing of hot-unplug (`covered-clean.md` line 19 and its `xen_pt` section), and the fuzzing of the Xen platform MMIO BAR (its `xen-platform` section). Rejected: dropping the table. The lane brief requires "downgraded and refuted claims (with the reason)" on this page and says "where the verifier corrected the finder, the verifier's verdict wins and the page says so"; each remaining row is a claim the finder made, with the evidence that corrects it.
2. `*trim` tags. Accepted (attempt 4): one row per tag with its parent build and binary kind.
3. Provenance of the 11.1.3 first runs on the LSI page. Accepted (attempt 4): the `first-runs/` row says they used the `main2` and `main2q` builds with the two DMA-helper patches and links the build tags.
4. Live-check start count. Accepted (attempt 4): three starts (domid 154 for the boot log and the dom0 process check, 165 and 167 for the default and empty kernel command lines), as both live logs show.
5. Small slips. (a) Accepted (attempt 4): stopping the bus master is in the mechanism, marked as source only ("no reproducer here does that"). (b) Accepted: plural. (c) Accepted: "Replays in the QEMU fuzz binary match the eject column", split in two sentences. (d) Accepted; same as Astra blocking 7.
6. D0 points. (a) Accepted: "more than one range", "more than one bounce-buffer pass". (b) Accepted: "The stubdomain makefile doesn't set it, and it isn't in the generated QEMU configuration header of any completed build". (c) Accepted: the Harness bullets are full sentences. (d) Accepted: "so the runs didn't exercise real block-device latency or a CD-ROM media change". (e) Accepted: "The diagnostic build ran ..." and "The prototype removed ..." repeat the noun. (f) Accepted: "The live check ran on a Qubes OS 4.3.2 test system installed in a KVM virtual machine." (g) Accepted: "In the logs, neutral names such as ... replace ...".

## Changes no point asked for

- Audit page, LSI section: the Upstream sentences got their own paragraph, so the paragraph about advisory 30 and the priority reads on its own.
- Campaign page: the new smoke-log sentence was split after the style check flagged three identifiers in one sentence (W11).

## Checks after this revision

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on all four pages; the one WARN left per page is S6 on the `Models used:` line, which is one required disclosure sentence.
- The tracker clone was fast-forwarded to the current tracker HEAD `dc221b98`; the 307 new files are unchanged by that.
