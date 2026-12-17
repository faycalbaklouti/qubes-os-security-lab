# COVERAGE-GAPS-20261217: summary

Planning lane, 17 Dec 2026, 00:15 to about 01:35 UTC. It maps what the audit still hasn't reviewed after round 4, ranks the gaps by the severity a finding could have, and writes the next wave's briefs. Nothing was posted, pushed, commented, mailed or queued, no lab was booted and no subagent was started. Deliverables in this folder: `PLAN.md` (the 98-row coverage table, the ratings of the 78 outside repositories and of the Whonix and Kicksecure organisations, the commits since 14 Dec, the advisories without an upstream link, the ranking, the hardware-only list, the schedule and the method), `briefs/EXP-U67.md` to `briefs/EXP-U73.md`, `NOTES.md`, this file and `STATUS`.

## Counts per status

| Status | 15 Dec (rows 1 to 96) | 17 Dec (rows 1 to 96) | 17 Dec with new rows 97 and 98 |
|---|---:|---:|---:|
| covered | 84 | 86 | 86 |
| partly | 10 | 8 | 9 |
| uncovered | 1 | 0 | 1 |
| hardware-only | 0 | 1 | 1 |
| tracker-only | 1 | 1 | 1 |
| Total | 96 | 96 | 98 |

Round 4 moved eight rows from partly to covered (3, 38, 58, 63, 69, 85, 94, 96), row 5 to hardware-only and row 95 from uncovered to partly. Six covered rows are re-opened as partly: 1 and 10 because the December Xen and Linux advisories (XSA-537, 538, 552 and XSA-544 to 547) landed in code those rows counted as read and nobody looked for siblings; 27 because EXP-U1's "Not checked" list on the update chain is still open; 40 because the VirtIO-GPU kernel patches became public and the frontend moved; 48 and 51 for Whonix (a time-sync scenario never run, and two packages both Qubes-Whonix templates install that were never cloned). New rows: 97 (QubesOS/linux-next `qubes-dev`, uncovered) and 98 (QubesOS/xen `dev-qubes`, partly). Row 33 stays partly and is left to the running EXP-U36-VER-GPT.

Of the 78 QubesOS repositories outside the lab clones, 33 carry no code, 27 have no boundary in R4.3 or R4.4 (not built for them, or infrastructure only), 15 are covered elsewhere, and 3 are gaps (`linux-next`, `xen`, `qubes-vhost-frontend`). Of the 113 active Whonix and Kicksecure repositories, 67 are cloned and at their audited commits; of the 46 that aren't, two reach the Qubes-Whonix templates (`desktop-config-dist`, `icon-pack-dist`).

## Ranked gaps and briefs

| Rank | Brief | Scope in one line | Worst plausible severity | Finder family | Verifier family |
|---:|---|---|---|---|---|
| 1 | EXP-U67 | Xen vCPU guest-registered areas and remote updates (XSA-552 class) and `grant_table.c` line by line, on 4.19.6-9 and 4.22 | any qube with two vCPUs corrupts Xen or another domain's memory (QSB class, default config) | Gemini (4 Neon) | Claude (Opus 5.5) |
| 2 | EXP-U68 | Xen p2m changes against IOMMU flushes and guest GFN bounds (XSA-537 and 538 classes) | a compromised sys-net or sys-usb reaches other domains' memory through stale IOMMU entries; on AMD hosts any HVM or PVH qube (QSB class) | Claude (Opus 5.5) | Gemini (4 Neon) |
| 3 | EXP-U69 | Linux Xen back ends: lifetime, teardown and cross-queue siblings of XSA-544 to 547, with memory-debug state storms, on 6.18.68 and 7.3.9 | any qube to dom0's kernel (blkback, pciback) or to its net qube's kernel (netback) | Gemini (4 Neon) | Claude (Opus 5.5) |
| 4 | EXP-U70 | R4.4 VirtIO-GPU second pass: the public `qubes-dev` kernel patches, the frontend's `xenbus` delta, an end-to-end run if the pieces interoperate | a guest to the backend domain's kernel or daemon (dom0 when the backend runs there), or one guest to another's buffers (R4.4 only) | Claude (Opus 5.5) | Gemini (4 Neon), GPT 6.3 Astra for kernel memory-safety claims |
| 5 | EXP-U71 | R4.4 hypervisor second pass: EXP-U56's 68 hunk-read files, FRED beyond F01, the Qubes commits on `dev-qubes` | guest to Xen in R4.4 | Gemini (4 Neon) | Claude (Opus 5.5) |
| 6 | EXP-U72 | dom0 update chain leftovers: UpdateVM side, a hostile UpdateVM end to end, `rpmcanon` differential fuzzing, `qvm-template-postprocess`, drpm, `Obsoletes:` | a compromised UpdateVM or a hostile repository behind it runs code in dom0 or replaces Qubes packages (critical) | Claude (Opus 5.5) | Gemini (4 Neon) |
| 7 | EXP-U73 | Whonix 18: `desktop-config-dist` and `icon-pack-dist` in both Qubes-Whonix templates, and sdwdate against a clock steered from the clock qube (sys-net) | code execution in sys-whonix or anon-whonix, or a Whonix clock an upstream net qube controls (anonymity) | Gemini (4 Neon) | Claude (Opus 5.5) |

Why this order: the first three are shipped R4.3 boundaries in a default install where fresh advisories show bugs are still being found (guest to Xen, guest to dom0 and net qube); the next two are code R4.4 will ship, where fixing before release has the most value (EXP-U70's code is days old and already had race and off-by-one fixes); EXP-U72 has the highest single-finding severity but the lowest likelihood, because its parsers were reviewed in depth; EXP-U73 is community software, default only when Whonix is installed. Effort: 4 to 8 hours each; PLAN.md section 4 has hosts and waves.

## Hardware-only gaps

| Row | Gap | Hardware needed |
|---:|---|---|
| 1, 3 | AMD SVM, NPT and AMD-Vi on bare metal (including EXP-U68's XSA-538 class) | an AMD Zen host with IOMMU and a spare PCIe device (`amd2` is off-limits) |
| 3 | an unassisted MSI-X race on bare metal | a spare MSI-X device not used by dom0 |
| 5 | lazy FPU and HWP channels where they are the default; E-core L2 and CPUID leaf 0x1F | AMD Zen (Family 25 or later) bare metal; an Intel 12th to 15th generation hybrid CPU |
| 11 | USB/IP behind a physical controller | a physical xHCI controller in sys-usb |
| 12 | dom0-kept buses | physical FireWire, Thunderbolt 3 or USB4, and CardBus controllers |
| 13 | GPU SR-IOV | an Intel GPU with SR-IOV (`xe`) |
| 37 | lock screen with display changes (qubes-issues#8225) | two or more monitors with hotplug |
| 39 | sys-gui-gpu | a GPU that can be passed through |
| 40, 97 | the device server's GPU path | a GPU in the backend domain |
| 44 | CTAP and U2F with a real token (optional) | a FIDO2 or U2F key |
| 56 | the measured launch of AEM and TrenchBoot | Intel TXT or AMD SKINIT with a TPM |
| 58 | SPI write protection, BIOS_CNTL and PRx locks, Boot Guard or CBnT, AMD PSB, ME or HAP, SMM lockdown, pre-boot DMA protection | a coreboot or Dasharo board |
| 82 | YubiKey login with the screen locker and login manager | a YubiKey |
| 95 | EXP-U56-F01 and FRED siblings on real hardware | Intel Panther Lake or Diamond Rapids, or AMD Zen 6 |

## Which model did which step

| Step | Model |
|---|---|
| Reading the lane inputs, the 15 Dec plan, summary and a brief; the first scp of round-4 records (00:15 to 00:18 UTC) | anthropic/claude-fable-5-1 (57 messages) |
| Three messages after the retry engine moved the session (00:20 UTC) | ai-gateway-anthropic/claude-fable-5-1 |
| Everything after 00:21 UTC: reading the round-4 summaries and verifiers, the delta reviews, the ledgers and covered-clean files; the probes on aws, aws2, perf2bm and perf3bm; the repository, Whonix and Kicksecure ratings; the 98-row table, the ranking, the seven briefs, PLAN.md, this file and STATUS | anthropic/claude-opus-5-5 (284 messages at 01:21 UTC, the rest on the same model) |

Counted from this lane's transcript (`/srv/lanes/COVERAGE-GAPS-20261217/out.jsonl` on aws2). The two model moves were the harness's retry engine after provider failures, not refusals; no Gemini or GPT model answered. skills loaded: clear-human-communication and qubes-description-quality (tool README) 2026-12-17 00:54 to 01:00 UTC; qubes-code-quality's change rules don't apply, because this lane writes no code, commit or public text.

## For the orchestrator

- Before the Xen briefs run live: perf2bm and perf3bm (and any nested base image) still have `xen-hypervisor-4.19.6-7`; R4.3 now ships 4.19.6-9 (QSB-130, QSB-131). Update them under `/root/e2e/LOCK`, or new hypervisor results describe a superseded build.
- At 00:5x UTC aws3, aws4 and e2e1 didn't answer ssh, and the standing lab behind `ssh dom0` is gone since the aws rebuild. The rebuilt aws host has `/dev/kvm`, 32 vCPU and about 120 GiB free but no `/srv/e2e` scripts or base images. Waves are in PLAN.md section 4: the source parts of EXP-U67, U68, U69 and U70 and all of EXP-U73 can start now.
- One user decision blocks routing for four briefs: where AI-prepared Xen security reports go (Xen's `AGENTS.md` says security@xenproject.org first; EXP-U56-F01 is held on it). EXP-U67, U68, U69 and U71 hold their Xen items the same way until it is decided.
- Map XSA-552 against tracker item 11327-02 (`verification/xen-recheck-2026-12-12/11327-02-vcpu-time-area-race.md`, "RFC prepared, not mailed yet") before anyone mails that RFC; EXP-U67 needs the answer too.
- Not re-checked here: whether `qubes-linux-kernel` 6.6.165 and 6.1.195 carry the XSA-544 to 547 fixes (EXP-U60 checked `main`, `stable-6.18` and `stable-6.12`).
- The task named rows 34 and 51 for the Whonix comparison; row 34 is the GUI daemon, so the comparison is against row 51 and the Whonix items of rows 47, 48 and 69.
- Waiting for writers, not coverage: EXP-U64-F02-WRITER-A2 and FINDINGS-EXP-U50-A2 stopped on Claude declines; the EXP-U65-01 and EXP-U50-01 texts for qubes-issues#6768.

## Checks

- Every row of the 15 Dec table was compared with the round-4 finder and verifier summaries; the re-opened rows rest on the s1 and s1b ledgers, the covered-clean files of EXP-U1, EXP-U4, EXP-U19, EXP-U26 and EXP-U56, and the QSB and XSA texts as quoted in the lane records.
- No duplicate check against submissions was needed: this lane prepares nothing that can become a PR, issue, comment or mail. Each brief tells its lane where to look.
- Style check, run for information with `--kind issue` (these are internal dispatch documents; nothing here is posted, published or queued). Results after one fix (the briefs had an unfilled `<repo>` path in their rules section, now worded without a placeholder):

| File | FAIL | WARN |
|---|---:|---:|
| SUMMARY.md | 83 (internal 48, model-name 33, disclosure 2) | 31 (S6 23, S11 5, W11 3) |
| PLAN.md | 420 (internal 380, model-name 38, disclosure 2) | 65 (S6 39, S11 16, W11 9, W12 1) |
| briefs/EXP-U67.md to EXP-U73.md | 80 to 96 each (internal 54 to 70, model-name 21 to 29, disclosure 2) | 61 to 81 each (S6, W11, S11, W12, one W6) |

  Every FAIL is a rule for public texts that an internal plan has to break: lane and audit IDs and lab host names (the task asks for them), model names (the task asks for a finder and a verifier per brief and a model record), and the public disclosure line. The WARNs are long sentences and semicolons (S6), parenthetical references (S11), identifier density (W11), possessives (W12) and one false positive (W6 on "In SUMMARY.md"). They were left, because the readers are the orchestrator and the lanes, who need the paths, commits and lane names in place.
