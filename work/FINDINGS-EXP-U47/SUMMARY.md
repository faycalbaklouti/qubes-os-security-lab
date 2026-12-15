# FINDINGS-EXP-U47: EXP-U47 results for the public tracker

`docs.patch` adds every result of EXP-U47 (stubdomain QEMU fuzzing follow-up) and its verification EXP-U47-ver to the tracker: the two confirmed QEMU bugs, the known and untriaged IDE results, the two Qubes patch-queue results, the claims that didn't hold up with their reasons, and what was checked and found clean. No result is a security issue under the Qubes threat model (the verifier's verdict, re-checked here: each bug stays inside the stubdomain of the qube that triggers it, and no step beyond it was shown), so there is no advisory page, and nothing was queued for posting (non-security submissions are stopped since 14 Dec).

Base: tracker `8c83b9b5b32be4c74c0cf3255d57135bfb0f86ee` (BASE.txt), the tracker HEAD on the lab host at 15 Dec 14:51 UTC; the clone was fast-forwarded twice on 15 Dec (to `dc221b98`, then to `8c83b9b5`), and none of the 18 commits in between touches these paths. The patch only adds files: 307 text files, no binaries (FILES.txt). No existing file is edited, renamed or moved. `git apply --cached --check` (temporary index) passes on the base and on the tracker head of 15 Dec 15:55 UTC (`2762b6c6`), which still has none of these paths. `docs.patch` is 2,907,112 bytes with no binary hunk; its four pages are byte-identical to the artifact of the clean council round 9.

Delivered in `R/FINDINGS-EXP-U47/` on the lab host: `docs.patch`, `BASE.txt`, `FILES.txt`, this `SUMMARY.md`, `lane-notes.md` (skills-loaded lines of every attempt) and `STATUS`. No proof-for-publish folder: every new file is in `docs.patch`.

## Pages

| Page | What it covers |
|---|---|
| `docs/audits/exp-u47-2026-12-14.md` | audit notes: every result with verdict, kind and where it went; what was audited and how; advice on tracker patch 0019; claims that didn't hold up; checked and found clean; not covered |
| `proofs/qemu-project__qemu__ide-trim-reset-abort/README.md` | the new IDE abort: ten-build matrix, mechanism, prototype fix state, the earlier known abort, the untriaged NULL address space, the known 9.0.2 division by zero |
| `proofs/qemu-project__qemu__lsi53c895a-unplug-uaf/README.md` | the LSI use-after-free (QSTUB-02 of advisory 30): ten-build matrix, three reproducers, live device-model check, upstream history |
| `proofs/QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-14/README.md` | the fuzzing campaign: what ran, build tags, harness, limits, source spot check |

## Findings

| Finding | Page | Verdict | Kind | Where it went | Source files (lab host, R = runs/completion-20261212) |
|---|---|---|---|---|---|
| IDE: a reset during a multi-pass TRIM aborts QEMU (upstream master and 11.1.3 abort; 9.0.2 only with tracker patch 0019) | IDE proof, audit notes | confirmed; the prototype fix is incomplete (verifier) | `bug:low` | tracker only | R/EXP-U47/finding-01/{poc,fuzz,patch,report.md}; R/EXP-U47-ver/logs/{matrix-70runs.txt,ide-*.txt,qtest-ide-test-*.txt,SHA256SUMS.txt}; R/EXP-U47-ver/reproducers/trim-1prd-*.qtest |
| lsi53c895a: unplug from SCRIPTS leaves a use-after-free (QSTUB-02, advisory 30) | LSI proof, audit notes | confirmed on master, 11.1.3 and 9.0.2 as shipped (two of three reproducers); tracker `11326c` fixes 9.0.2 | `bug:low` | tracker only; upstream QEMU #3777 (not ours) reported it in May 2026 | R/EXP-U47/proof-for-publish/qstub02-lsi53c895a-unplug-uaf/; R/EXP-U47/qstub02/; R/EXP-U47-ver/logs/{lsi-*.txt,matrix-70runs.txt,qtest-fuzz-lsi53c895a-*.txt,aws4-lab-dom0-live.log,aws4-lab-dom0-vmpath-dmargv.log,duplicate-and-gitlab-check.txt}; R/EXP-U47-ver/reproducers/qstub02-acpi-ssm.qtest |
| IDE: a reset while a DMA waits for another request's bounce buffer aborts QEMU (known from EXP-U20) | IDE proof, audit notes | confirmed, still reachable | `bug:low` | tracker only | R/EXP-U47/finding-01/fuzz/{gdb-fixed-r43f2.log,fuzz-replay.txt,replay-*.log} |
| IDE, seeded reruns on the 11.1.3 fuzz build: NULL address space in the DMA unmap path (seeds 404, 606) | IDE proof, audit notes | untriaged | not judged | tracker only | R/EXP-U47/finding-01/fuzz/seed404-main2.log, seed606-main2.log |
| IDE on 9.0.2 as shipped: division by zero in `ide_set_sector()` (seeds 404, 505, 606) | IDE proof, audit notes | known; fixed by tracker patch 0018 | n/a | tracker patch 0018, advisory 46 | R/EXP-U47/finding-01/fuzz/seed*-r43.log |
| Qubes patch 0005 (`xen_pt` save-back): one more effect of the same loop, from source review | audit notes | known defects confirmed; the extra effect from source review, not tested on its own | `bug:low` | known defects: QubesOS/qubes-issues#11403 (ours); the extra effect: audit page only | R/EXP-U47/covered-clean.md; R/EXP-U47-ver/logs/source-spotcheck.log; tracker proofs/t6-live__stubdom-xen-pt-patch0005/xen_pt-patch0005-fix.diff |
| Qubes patch 0007 (hide MSI-X) is dead code | audit notes | confirmed by source and build logs; no effect | n/a | audit page | same, plus R/EXP-U47/logs/build-*.out |
| Fuzzing of PCI passthrough, the Xen platform device, IDE on 11.1.3, the CD drive, the default device set and LSI with unplug; source review of nine areas | campaign proof, audit notes | clean, with the stated limits | n/a | campaign proof, audit page | R/EXP-U47/{campaign-stats.md,harness/,campaign/,smoke/,logs/build-*.out}; R/EXP-U47-ver/logs/source-spotcheck.log |

## Claims that didn't hold up

Each row is a claim the finder made in its own files, checked against the raw logs or upstream records. The verifier's verdict wins where it corrected the finder; the audit page's table has the same eight rows.

| Finder claim (where) | What the logs and upstream show | Checked by |
|---|---|---|
| The prototype IDE fix works (`findings.json`, `report.md`) | Still aborts with one 16 KiB PRD entry on all three trees (`ide-*-patched-1prd-srst.txt`) | verifier |
| `095c08a7ba68` is in 11.0, 10.2.3 and 11.0.1 (`report.md` line 11) | GitLab tag API: first in v11.1.0-rc0; in v11.1.0 to v11.1.4 and v11.2.0-rc0 to rc4 only | this lane |
| `ide-test` on master: 28 ok, 1 skip (`report.md` lines 73-74) | TAP plan 1..28: 27 pass plus 1 SKIP | this lane |
| All five aborts of the 9.0.2 `ide-hd` job are the TRIM abort (`campaign-stats.md` last line, finder SUMMARY) | 5 `ABRT` lines with no assertion text; no saved input crashes alone | this lane, round-1 critics |
| A dynamic ACPI-eject test and the `xen_pt` fuzzing covered the hot-unplug teardown (`covered-clean.md` line 19 and its `xen_pt` section) | No log of the test on the lab host or the old lane host; `harness/targets.sh` gives the `xenpt-*` targets only `xen-pci-passthrough`, so no input could unplug the device | this lane, round-2 critics |
| The fuzzing covered the Xen platform MMIO BAR (`covered-clean.md`, `xen-platform` section) | wave 1 log has `platform_mmio_read`, not `platform_mmio_write`; the write handler is a `DPRINTF` compiled out unless `DEBUG_PLATFORM` (all three trees) | this lane |
| The fuzz builds carried the Patch 0005 fix (finder SUMMARY build table, `covered-clean.md`) | `build-main2.out` has no such step; `build-r43f2.out` is a failed compile; the published `build.sh` step isn't in the completed log | this lane, round-1 critics |
| On 9.0.2 the LSI bug needs a clock step (`findings.json`) | The single-step reproducer shows it without one | verifier |

Removed in this revision because no one had claimed them: "The IDE abort affects R4.3.2" (the finder's `report.md` line 36 says R4.3.2 as shipped is "not affected") and "No upstream report of the LSI bug exists" (neither the finder nor advisory 30 says so; the LSI page says earlier work missed #3777).

Also corrected, not shown on the pages: the verifier's closing dates of QEMU #4052 and #905 (the GitLab API gives 27 July 2026 for both; the page says "closed in July 2026"); the 9.0.2 fix arm of the verifier's LSI matrix used the tracker's `11326c`, not the Gemini prototype.

## Duplicate check

Re-run on 15 Dec 13:25 UTC and again at 15:20 UTC: the tracker HEAD (`8c83b9b5`; the 18 commits since the earlier base touch none of these paths), `docs/submissions.md`, every JUDGE-QUEUE dir (items, claimed, done, held) and the GitHub snapshot (taken 2026-12-15T13:08:50Z). The only related item of ours is QubesOS/qubes-issues#11403 (Patch 0005), which the audit page links as the home of the known defects. Nothing of ours covers the IDE abort or the LSI use-after-free, and no queue item mentions EXP-U47. Upstream QEMU #3777 (not ours) already reported the LSI use-after-free; the pages cite it. No new submission was prepared.

## For the orchestrator (outside this patch)

1. Advisory 30 (`advisories/02-outside-threat-model-worth-fixing/30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md`): its proof-limit row predates this reproduction, and its HIGH upstream label conflicts with the QEMU classification quoted on #3677. A documentation lane should update both and link the LSI proof.
2. Tracker patch `p3-qemu-902/0019` brings the IDE abort into 9.0.2. Advisory 46 still lists the multi-range TRIM hang as "not backported", and neither advisory 46 nor the patch README mentions the abort. The audit page advises keeping 0019 in the series; the owners decide whether to add a complete fix (the prototype is incomplete).
3. EXP-U20 (the 13 December round) has no tracker page and no FINDINGS lane; the pages say its results aren't published yet. It needs its own FINDINGS lane.
4. The untriaged NULL address space on the 11.1.3 fuzz build needs a triage lane: rerun seeds 404 and 606 on stock 11.1.3 and with EXP-U20's DMA-helper patches, and compare with EXP-U20's 0018 attribution and QEMU #3957.
5. The prototype fixes are described, not published: the IDE prototype (Claude Opus 5.5) is incomplete; the LSI prototype (Gemini 4 Carbon, QSTUB02-REPRO lane) needs a Fable rewrite before it is ever published or submitted.
6. Index pages (README.md, advisories/README.md, docs indexes) were not edited; the documentation lanes should link the audit page and the three proof folders.
7. The existing folder `proofs/t6-live__stubdom-xen-pt-patch0005/` carries an internal lane name; the audit page links it as it is (no renames allowed).
8. This lane can't read the status room. If an orchestrator note quoted one of the finder's claims in the table above, it needs a short correction note.
9. Lane host: this sixth attempt ran on the host the SSH config calls `aws4` (`<lab-host>`, boot_id `f5499e3c`), not on `aws2` (`qubes-lab-aws2`, boot_id `e8ad5338`), which holds the finder transcripts. The finder's SUMMARY calls the second build host `aws4` with the same boot_id; the pages name neither.

## Checks

- `render_md.py --check` (`/srv/lanes/venv-render`): 0 errors, 0 warnings on all four pages after the last edit. One WARN of the round-2 text (an 89-character unbreakable run in an LSI table cell, from an inline link URL) was removed by using a reference-style link. Screenshots in `render4/` were looked at after the round-2 revision (audit page desktop and phone, LSI page phone) and after the round-3 revision (campaign Builds section, desktop): text, headings and tables render as intended; on a 390 px phone the wider tables scroll sideways, as GitHub does.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 FAIL on all four pages. One WARN each: S6 long sentence on the `Models used:` line, kept as one sentence because it is the required one-line disclosure of every step and model. A W11 (three identifiers in one sentence) on the campaign page was fixed.
- Scrub scan of all 307 files (`notes/r3/scrub.py`): no IP address, instance ID, lab host name, internal path, lane ID (apart from the page path the brief fixes) or credential. Left on purpose: two 32-hex strings, the public build-host tags in the official kernel `Linux version` banners of the live boot log; `/var/tmp/verify`, the neutral name that replaced the verifier's work path; boot IDs in the campaign statistics and logs.
- The tracker's own `verification/maintainer-triage/secret_scan.py` on a temporary index holding the 307 files: PASS.
- `docs.patch`: `git apply --cached --check` against temporary indexes of the base `8c83b9b5` and of the tracker head `2762b6c6`: OK on both.
- Facts re-checked against the files in this session: the file lists of patches `0019`, `11326c` and both prototypes; advisory 30 lines 8, 9 and 25; the `NEW_FUNC` lines of the wave 1 Xen platform and LSI logs; `harness/targets.sh` object sets; `campaign-stats.md` rows, totals and per-target sums; the three live-check starts (domids 154, 165, 167); `matrix-70runs.txt` and `SHA256SUMS.txt`; the build provenance of every tag (`harness/build.sh`, `reproducer/build.sh` and `build2.sh`, the verifier's own build script in its transcript); `platform_mmio_write` at v9.0.2, v11.1.3 and `20c0565dea`; the GitLab tag list of `095c08a7ba68`; the spot-check line on MSI-X reads; the `CONFIG_STUBDOM` count in the build logs; each claims-table row against the finder's own files.
- Left out on purpose: binary crash inputs and fuzz corpora (LFS rule), the captured host device configuration space (device identifiers), both prototype fixes, and lane notes written by Gemini (`tracker-notes.md`, `covered-clean.md`, finder and verifier summaries), whose facts were checked and rewritten, not copied.

## Council

All rounds: `--kind prose --repo faycalbaklouti/qubes-os-security-lab`, artifact `prose.patch` (the four pages as they will be published), context `EVIDENCE.md` and the previous round's `RESPONSES.md`. Records: `/srv/lanes/council/FINDINGS-EXP-U47/round-N/` here and `R/COUNCIL/FINDINGS-EXP-U47/round-N/` on the lab host (PROMPT.md, each critic's answer, SUMMARY.md, RESPONSES.md).

| Round | Author | Valid critiques (verdict) | Not done | Result | Answers |
|---|---|---|---|---|---|
| 1 (14 Dec) | Claude Opus 5.5 | Gemini 4 Neon (blocks), Gemini 4 Carbon (blocks; partly answered by Gemini 4 Neon and Claude Opus 5.5 as refusal fallbacks) | GPT 6.3 Astra (no review), Claude Fable 5.2 (no review) | blocking, 11 points | `round-1/RESPONSES.md` |
| 2 (15 Dec) | Claude Opus 5.5 | GPT 6.3 Astra (blocks, 7 points), Gemini 4 Neon (blocks, 3 points) | Claude Fable 5.2 (routing line only), Gemini 4 Carbon (cut off); `council.py` stopped with attempt 4 before writing SUMMARY.md | blocking (no SUMMARY.md) | `round-2/RESPONSES.md` |
| 3 (15 Dec) | Claude Opus 5.5 | Gemini 4 Neon (blocks, 2 points) | GPT 6.3 Astra (routing line only), Gemini 4 Carbon (900 s timeout) | incomplete | `round-3/RESPONSES.md` |
| 4 (15 Dec) | Claude Opus 5.5 | GPT 6.3 Astra (blocks, 3 points) | Gemini 4 Neon and Gemini 4 Carbon (900 s timeouts) | incomplete | `round-4/RESPONSES.md` |
| 5 (15 Dec, arbiter) | Claude Opus 5.5 | none | all three: every call returned "502 gateway upstream error: ECONNRESET" (14:27-14:30 UTC) | incomplete, no review | `round-5/RESPONSES.md` (no points; re-run as round 6) |
| 6 (15 Dec, arbiter re-run) | Claude Opus 5.5 | GPT 6.3 Astra (ready after non-blocking changes), Gemini 4 Neon (ready after non-blocking changes), Gemini 4 Carbon (ready) | none | clean, 0 blocking points | `round-6/RESPONSES.md`: all eight non-blocking changes applied, as the arbiter round directs |
| 7 (15 Dec, confirmation) | Claude Opus 5.5 | Gemini 4 Neon (ready, no change), Gemini 4 Carbon (ready, no change) | GPT 6.3 Astra (routing line only) | incomplete (one family), 0 blocking points | `round-7/RESPONSES.md`: nothing to change |
| 8 (15 Dec, confirmation repeated, byte-identical text) | Claude Opus 5.5 | Gemini 4 Neon (ready, no change), Gemini 4 Carbon (ready, no change) | GPT 6.3 Astra (routing line only) | incomplete (one family), 0 blocking points | `round-8/RESPONSES.md`: nothing to change |
| 9 (15 Dec, confirmation repeated, byte-identical text) | Claude Opus 5.5 | GPT 6.3 Astra (ready), Gemini 4 Neon (ready), Gemini 4 Carbon (ready) | none | **clean, 0 blocking points** | `round-9/RESPONSES.md`: no change on any point |

Every point of every valid critique was answered, and all were accepted apart from these, each rejected with its reason: deleting or dropping the claims table (round 1, Neon blocking 8 and Carbon blocking 1; round 2, Neon non-blocking 1; the brief requires refuted claims with their reasons), editing the copied `campaign-stats.md` (round 2, Astra blocking 5; copied logs stay byte for byte, and the correction sits beside each link to it), and dropping the sentence on why nothing went upstream (round 4, Astra non-blocking 3; it states the audit's 14 Dec rule, which answers the reader's first question). `council.py` calls a round clean only with valid critiques from two families other than the author's, so rounds 3 and 4 counted as incomplete although each had a valid critique. Round 5 was the arbiter round the council skill prescribes after round four; it got no review because of a gateway outage, and round 6 re-ran it on byte-identical pages.

Size of each revision (`git diff --no-index --shortstat` against the round's input, visible words) is recorded in each round's RESPONSES.md; the pages grew from 2096/995/1588/1603 words (round-1 input: audit, campaign, IDE, LSI) to 2516/1467/1898/2033, each addition answering a point that asked for a qualifier or a missing fact.

COUNCIL-RESULT FINDINGS-EXP-U47 round 9: clean (3 valid critiques, 0 blocking points).

## Models per step (from the transcripts)

| Step | Model | Evidence |
|---|---|---|
| Finding (EXP-U47): harness, builds, fuzzing, triage, source review | Claude Opus 5.5, Gemini 4 Neon, Gemini 4 Carbon; the lane's 9 Claude Fable 5.2 turns all ended in errors with no tool call or text (re-counted 15 Dec on the old lane host) | `aws2:/srv/lanes/EXP-U47/{attempt-1/,}out.jsonl` |
| Reproducers | Claude Opus 5.5 (IDE and LSI), Gemini 4 Neon (LSI runs) | same |
| Prototype fixes (not published) | IDE: Claude Opus 5.5; LSI: Gemini 4 Carbon (QSTUB02-REPRO lane) | finder SUMMARY.md |
| Verification (EXP-U47-ver): builds, ten-build matrix, source spot check, upstream search, live check | Gemini 4 Carbon (the live check), Gemini 4 Neon | verifier SUMMARY.md and transcript |
| This lane: reading and fact checks | Claude Fable 5.2 (attempt 1: 62 tool calls, 36 of them log, hash or matrix checks; attempt 2: 20), Claude Opus 5.5 (attempts 1 and 3 to 6); Claude Fable 5.1 (attempt 3: 17 tool calls, reads only, nothing written, not credited) | this lane's `attempt-*/out.jsonl` and `out.jsonl` |
| This lane: page text, proof-folder copies and scrub, checks, RESPONSES.md, this summary | Claude Opus 5.5 (every write or edit of the pages; attempt 6 through `ai-gateway-anthropic/claude-opus-5-5` after the direct route was suspended) | same |
| Other models in this lane | GPT 6.3 Astra: 3 turns (attempts 1 and 3), all errors, nothing used | same |
| Council critics (review of the text) | Gemini 4 Neon (rounds 1-4 and 6-9), Gemini 4 Carbon (rounds 1 and 6-9; in round 1 partly answered by Gemini 4 Neon and Claude Opus 5.5 as refusal fallbacks), GPT 6.3 Astra (rounds 2, 4, 6 and 9) | each round's `SUMMARY.md` ("actual" models) |

The pages' `Models used:` lines follow this table.

## Deviations from the brief

- Council `--author anthropic/claude-opus-5-5`, the model that wrote the pages (the 15 Dec rule names the model actually running), instead of `anthropic/claude-fable-5-2`.
- Council artifact: the four prose pages (`prose.patch`) instead of the whole `docs.patch` (2.9 MB, nearly all copied logs); the evidence paths and the previous round's answers went in as `--context`.
- Base: the tracker HEAD of 15 Dec 14:51 UTC (`8c83b9b5`) instead of the HEAD at first clone, so the patch is checked against the tracker the publisher applies it to.
- Council rounds: nine instead of at most four plus one arbiter round. Round 5 (the arbiter round) got no review because of a gateway outage and was re-run as round 6, which was clean and asked for small non-blocking changes; the council skill says to follow the arbiter, and those changes made the text differ from what round 6 judged. Rounds 7 and 8 judged the final text with no point to change but only one family answered, so round 9 repeated them on the byte-identical text and came out clean.
- Round 2 of the council was cut off when attempt 4's session ended: two critiques are complete (both blocking), Carbon didn't finish and `council.py` wrote no `SUMMARY.md`. Its RESPONSES.md answers both complete critiques and says so.
- The "Claims that didn't hold up" section stays although round-1 critics asked to delete it: the brief requires refuted and downgraded claims with their reasons. Round 2's request to edit the copied `campaign-stats.md` was declined because copied logs stay byte for byte; the correction sits beside each link to it.
