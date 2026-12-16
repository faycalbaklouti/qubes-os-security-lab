# SUMMARY: FINDINGS-EXP-U42-A2, audit EXP-U42 published in the tracker

`docs.patch` publishes every result of audit EXP-U42 (UEFI installs of Qubes OS 4.3.2, `xen.efi`, the unified Xen image) in `faycalbaklouti/qubes-os-security-lab`. It has one audit notes page, nine new proof folders, three rerun sub-folders in proof folders that already exist, one added paragraph in each of their three parent READMEs, and the raw logs, scripts, screenshots and prototype patches. There is no advisory page: none of the six findings is a security issue (finder and verifier agree, all `bug:low`). Nothing was queued, posted, pushed or mailed.

This lane continues FINDINGS-EXP-U42, which was stranded on lanes4. It started from that lane's round-9 text (`built-on/FINDINGS-EXP-U42-docs.patch`), answered every round-9 point (`round-9-RESPONSES.md`), re-checked the changed claims against the raw logs and the current tracker, and ran its own council (item FINDINGS-EXP-U42-A2, rounds 1 to 3).

## Deliverable

- `docs.patch`: `git diff --binary` of the clone against `BASE.txt` (`f5f888edd5395f5700af53150fa20a4194c5ffdf`, 2026-12-16T06:31:12Z), with the new files added by `git add -N`; 131 files (128 new, 3 modified), listed in `FILES.txt`. The nine PNG files are raw binary in the patch, as in the earlier lane's patch; `git add` in the tracker turns them into LFS pointers.
- Publisher replay (`apply-test.sh` in this lane dir: fresh clone, `git apply --3way`, `git add -A`, the tracker's three gate checks), run on the final patch at the base and at the tracker HEAD of 07:10 UTC, `135db2a497d959ad5d386cb022ae6d722ccfc8f8`: both apply cleanly; 131 files staged, the 9 PNG files stored as LFS pointers (8 objects, because the two Secure Boot refusal captures are identical), `check_index.py` OK, `test_index.py` OK, `secret_scan.py` OK.

## Findings

| # | Finding | Page | Verdict | Where it went | Sources |
|---|---|---|---|---|---|
| 1 | Fresh R4.3.2 UEFI installs boot through the installer's GRUB stub, which lacks `--root-dev-only`; a disk with the `/boot` UUID can supply the boot menu if GRUB finds it first | `proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/` | confirmed, `bug:low` | this tracker only | EXP-U42 `finding-01/report.md`, `proof-for-publish/QubesOS__qubes-anaconda__efi-stub-root-dev-only/raw/`; EXP-U42-ver `raw/perf3bm-esp-stub.log`, `raw/uuid-exposure.log`, `raw/source-reads.log`, `raw/upstream-anaconda-efi.txt` |
| 2 | `25_unified_xen_linux`: missing module name, chainload from ext4, one `--`; dom0 doesn't boot | `proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/` | confirmed, `bug:low` | this tracker only | EXP-U42 `finding-02/report.md`, its proof-for-publish raw folder; EXP-U42-ver `raw/source-reads.log`, `raw/spot-checks.log` |
| 3 | `generate-boot-img.sh` writes an empty `bootx64.efi`; 100 MiB ESP | `proofs/QubesOS__qubes-vmm-xen-unified__generate-boot-img/` | confirmed, `bug:low` | this tracker only | EXP-U42 `finding-03/report.md`, its raw folder; EXP-U42-ver `raw/source-reads.log` |
| 4 | xen-hypervisor `%post` can't read efibootmgr 18 output; a custom `xen.efi` directory keeps the old Xen | `proofs/QubesOS__qubes-vmm-xen__xen-efi-custom-dir/` | confirmed, `bug:low` | this tracker only | EXP-U42 `finding-04/report.md`, its raw folder; EXP-U42-ver `raw/source-reads.log` |
| 5 | `qubesbuilder.PESign` cuts input at 100,000,000 bytes, so its 100 MiB check can't fire | `proofs/QubesOS__qubes-builderv2__pesign-size-guard/` | confirmed, `bug:low` | already in this tracker (advisory 53 row 2, e4 patch set); no new item | EXP-U42 `finding-05/report.md`, its raw folder; EXP-U42-ver `raw/head-100MB.log` |
| 6 | `pecheck --strict` accepts overlapping and out-of-image sections | `proofs/QubesOS__qubes-pecheck__section-layout-checks/` | confirmed, `bug:low` | this tracker only | EXP-U42 `finding-06/report.md`, its raw folder; EXP-U42-ver `raw/pecheck-reverify.log`, `raw/pe_mutate.py` |

The verifier confirmed all six and changed no verdict, so no page reports a correction of the finder's verdict. The audit page lists five claims of the finder's working notes that the raw logs don't support (found by FINDINGS-EXP-U42 when it checked the notes against the logs), with what the logs show instead.

All six findings are on the audit notes page `docs/audits/exp-u42-2026-12-14.md`, which also carries:

- Observations that are not findings: Secure Boot with test keys (`proofs/QubesOS__qubes-vmm-xen-unified__uki-secure-boot-test-keys/`), the firmware fallback path and the ESP readers in dom0 (`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/`), dom0 halting under OVMF with S3 (`proofs/linux__xen-pv-dom0__e820-acpi-nvs-s3/`).
- Earlier findings repeated on the UEFI install: the kernel-install plugin (`proofs/QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18/r4.3.2-dom0/`, held PR item `EXP-U3-ver-xen-efi-install-pr`), the initramfs and a second `qubes_dom0` volume group (`.../dracut-lvm-system-devices/uefi-nvme-rerun/`, qubes-issues#11407 and qubes-core-admin-linux#255, both open), the `OEMDRV` kickstart (`.../no-auto-oemdrv/uefi-iso-rerun/`, qubes-issues#11406 and qubes-anaconda#43, both open).
- Checks that found no new bug, and what was audited and how (component versions and commits, the four kinds of evidence, no fuzzing).

## Duplicate and state checks (16 Dec, 06:30 UTC)

- JUDGE-QUEUE `items/`, `claimed/`, `held/`, `done/`: nothing about findings 1 to 6; FINDINGS-EXP-U42 queued nothing.
- `docs/submissions.md` (last change 04:57 UTC) and the GitHub snapshot (`taken_at` 06:16:18Z): only the three repeated earlier findings have submissions, and all four of those items are open.
- Finding 5 is a duplicate of our own tracker entry (advisory 53, row 2, and the e4 patch set), not of a GitHub submission; its page says so.

## Models per step

| Step | Model |
|---|---|
| Findings, OVMF boot runs, reports and prototype patches (EXP-U42) | anthropic/claude-opus-5-5 for waves 1 to 4b, wave 4c section 12, the offline inventory and the first prototype patches; ai-gateway/gemini/gemini-4-neon (refusal fallback) for wave 4c-13, waves 5 to 7, the `pecheck` and PESign harness runs and the report files (EXP-U42 `SUMMARY.md`) |
| Verification (EXP-U42-ver) | anthropic/claude-fable-5-2, as the refusal fallback after anthropic/claude-opus-5-5 declined (EXP-U42-ver `SUMMARY.md`) |
| First page texts, repeat runs, source check, KSM check, nine council rounds (FINDINGS-EXP-U42 on lanes4) | anthropic/claude-fable-5-2, anthropic/claude-fable-5-1 and anthropic/claude-opus-5-5, from that lane's NOTES.md and the author lines of its council rounds; its transcripts are on lanes4, which is unreachable, so the per-page split comes from the pages' own `Models used:` lines |
| Critics of FINDINGS-EXP-U42 (rounds 1 to 9) | anthropic/claude-opus-5-5 (round 1), openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, ai-gateway/gemini/gemini-4-carbon |
| This lane: round-9 answers, revision of all pages, claim and scrub checks, style and render checks, publisher replay, council answers, these notes | anthropic/claude-opus-5-5 (this session's transcript: every assistant message on anthropic/claude-opus-5-5, no refusal fallback) |
| Council FINDINGS-EXP-U42-A2, rounds 1 to 3 (cut pass and reader) | openai/gpt-6.3-astra |

The pages' `Models used:` lines already name Claude Opus 5.5 for the text, so this lane's revision needed no change there.

## Checks

- style-check `--kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 FAIL on all 13 new pages. The three parent READMEs have the same FAIL and WARN lists as at the base (older text by other lanes, including their per-step model tables); the added paragraphs add none. Answers to the remaining WARNs:
  - S6 long sentence on the `Models used:` line (8 pages): it is the model line, a list of steps in the form 195 proof pages of the tracker use; model names go only there (D6 row 8).
  - W11 in Reproduce steps (GRUB stub page line 120, GRUB entry page lines 82 and 83, custom-directory page line 59, `pecheck` page line 72): the reader types these exact paths and commands.
  - W11 in the sentence that lists the placeholders of the logs (GRUB stub page, install page): it names the exact strings a reader finds in the raw logs.
  - Lead names code (the three rerun pages): sentence 1 names the label, volume group or file the test is about (W1), as decided in round 8 of the earlier item.
  - Lead names code (GRUB entry page): council round 1 cut the first sentence because it repeated the title (T6). The title states the problem in plain words, and the sentence that now opens the page says which package ships the image.
  - W11 on the custom-directory page, line 40 (from round 3, edit 23): the sentence names the option, the file and the directory that a reader checks against the script.
- render_md.py `--check`: 0 errors and 0 warnings on all 13 new pages; the parent READMEs show the same two wide tables and two unlabelled code blocks as at the base. Screenshots looked at: the audit page (desktop and phone, lead and findings table) and the GRUB entry page with its run screenshots.
- Claims re-checked against the raw logs for every sentence this lane changed (list in NOTES.md), plus a scrub check of all 131 files (no lab host, address, instance ID or lane name).
- Council: the earlier item's round 9 is answered in `round-9-RESPONSES.md`. FINDINGS-EXP-U42-A2 round 1: clean (21 cuts: 20 kept, 1 restored in merged form; the reader restated the lead). Round 2: clean (20 edits: 11 taken, 5 taken with a change, 4 not taken, each with its reason). Round 3 (the last allowed): clean (41 edits: 33 taken, 6 taken with a change, 2 not taken, each with its reason; the two that `council.py` reported as not found quote text with escaped quotes and were matched by hand). No text changed after round 3 apart from its edits (edit 3 with the noun "the six" put back where a cut had removed it) and one trailing space they left. Every round's `SUMMARY.md` and `RESPONSES.md` are in `/srv/lanes/council/FINDINGS-EXP-U42-A2/` and `COUNCIL/FINDINGS-EXP-U42-A2/` on the lab host.

## Not done, and follow-ups

- Index pages (`README.md`, `advisories/README.md` and others) were not edited, as the brief says: the documentation lanes add the links to the audit page and the new proof folders.
- `/srv/lanes/FINDINGS-EXP-U42/tracker` doesn't exist on aws2; the earlier lane's clone was on lanes4, which is unreachable, so it couldn't be removed. This lane's own clone, `/srv/lanes/FINDINGS-EXP-U42-A2/tracker`, is removed.
- The rerun in `r4.3.2-dom0/` meets unblock condition 2 of the held item `EXP-U3-ver-xen-efi-install-pr` (a real R4.3.2 dom0 run, published in the tracker once this patch lands). Nothing was queued for it: non-security submissions are stopped, and the item belongs to its judge.

## Files in this lane dir

`docs.patch`, `BASE.txt`, `FILES.txt`, `SUMMARY.md`, `STATUS`, `NOTES.md`, `PLAN.md`, `round-9-RESPONSES.md`, `COUNCIL-CONTEXT.md`, `EVIDENCE.md`, `docs-prose.md`, `docs-prose-r2.md`, `docs-prose-r3.md` (the texts each council round judged), `apply-test.sh`, `built-on/` (the earlier lane's patch and its round-9 critiques).
