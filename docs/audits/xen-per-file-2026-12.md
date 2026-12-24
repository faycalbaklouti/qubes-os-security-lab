# Xen per-file audit: 24 December 2026

The audit sent all 31 Xen reports and filed all 12 Qubes tracking tickets for batches B4 through B12 by 24 December 2026. All 15 C5 lab lanes remain open.

The audit finished its first pass over all guest-reachable and dom0-class chunks in scope across both Xen trees. By 17:35 UTC on 22 December 2026, all 1,226 leads had source verdicts and 27 still needed lab retries.

These results are not Qubes Security Bulletins or Xen Security Advisories. A lab result does not by itself establish a security impact on Qubes OS 4.3.

## Scope and method

The audit used signed Xen releases and applied the Qubes dom0 patch sets in package order. `r44` covers the full scope for Xen 4.22.0-1. `r43` covers 105 files from Xen 4.19.6-9 that the newer review could not stand in for.

| Tree | Xen commit | Qubes commit |
|---|---|---|
| r44 | `d45d5687f1` | `9b0525df4bcc` |
| r43 | `54ee7c511a` | `60777e871b5a` |

The r44 build applied 64 dom0 patches. The r43 build applied 84.

Build records set the scope for the release hypervisor and selected dom0 tools. On r43, the audit reviewed files separately if they were outside r44 scope, changed by more than 20% of their lines, or touched by a Qubes release4.3 patch.

The first review recorded a verdict for each function in a chunk. A second reviewer assessed the leads and spot-checked sampled clean rows. The audit tracked lab results and reporting decisions separately from source verdicts.

| Class | Scope |
|---|---|
| G | Code reachable from a guest under the Qubes configuration in scope |
| D0 | Code reached only by dom0, the toolstack or hardware events |
| BOOT | Boot and platform initialization code |

## Coverage by tree and class

| Tree / class | Reviewed | Data only |
|---|---:|---:|
| r44 G | 265/265 | 0 |
| r44 D0 | 52/52 | 0 |
| r44 BOOT | 60/70 | 10 |
| r43 G | 84/84 | 0 |
| r43 D0 | 16/16 | 0 |
| r43 BOOT | 17/18 | 1 |

The audit intentionally skipped the 11 data-only BOOT chunks. They contain linker scripts and font bitmaps.

<details>
<summary>Which chunk ledgers took one pass or needed a redo?</summary>

| Tree / class | Written in one go | Redone |
|---|---:|---:|
| r44 G | 36 | 8 |
| r44 D0 | 49 | 0 |
| r44 BOOT | 58 | 1 |
| r43 G | 6 | 1 |
| r43 D0 | 16 | 1 |
| r43 BOOT | 14 | 0 |

</details>

### Function verdicts

The first pass marked 1,024 functions with leads. Lead verdicts count reports, not functions. A function can have more than one lead, and verifiers can record additional variants. A clean row means the first pass found no lead for that function. “Not built” and “Unreachable” refer to the configuration and paths in scope.

| r44 verdict | G | D0 | BOOT |
|---|---:|---:|---:|
| Clean | 3833 | 82 | 30 |
| Lead | 614 | 109 | 73 |
| Not built | 464 | 22 | 129 |
| Unreachable | 1955 | 1038 | 991 |

| r43 verdict | G | D0 | BOOT |
|---|---:|---:|---:|
| Clean | 1121 | 17 | 5 |
| Lead | 183 | 31 | 14 |
| Not built | 93 | 19 | 13 |
| Unreachable | 460 | 241 | 160 |

### Calibration

The finders identified 3/3 previously known defects seeded for calibration, with 0 partial finds and 0 misses. All 3 calibration chunks finished, with 9 leads recorded. These counts sit outside the production tables. They do not estimate recall for unseeded code.

## Source verification

No second source passes were pending. Of 1,419 clean-row spot checks, 1,411 agreed and 8 disagreed. Reviewers redid the disagreements. The collector reported 0 problems with its input records.

| Verdict | Total | Cross-family |
|---|---:|---:|
| `code-note` | 517 | 517 |
| `confirmed-source` | 11 | 11 |
| `duplicate` | 488 | 488 |
| `needs-lab` | 113 | 106 |
| `refuted` | 97 | 97 |

“Cross-family” means the source verifier used a different model family from the first pass. The total includes 7 same-family `needs-lab` verdicts.

| Same-family entries |
|---|
| `V-001B-03` |
| `V-001B-04`, `V-002-01`, `V-009-02` |
| `V-016-01`, `V-016-02`, `V-026-01` |

The collector keeps these first-pass variants because they have lab records. A replacement verification pass can list the same defect under another ID.

## Lab results and reporting status

### Lab results on 22 December 2026

| Outcome for `needs-lab` leads | Count |
|---|---:|
| Reproduced | 55 |
| Not reproduced | 3 |
| Blocked | 28 |
| Pending lab retry | 27 |

Lab records for leads with other verdicts add 3 reproductions and 2 blocked results. The findings index has 69 entries: 58 lab reproductions across all verdicts and 11 source confirmations. It does not count distinct vulnerabilities or published reports.

### C5 lab status on 24 December 2026

A new KVM host is online for Qubes OS 4.3.2 tests with nested AMD-V. All 15 C5 lab lanes remain open (0/15 complete). These counts refer to lab assignments, not the individual leads in the 22 December table.

<details>
<summary>Open C5 lab lanes</summary>

`XL-001C`, `XL-006C`, `XL-007C`, `XL-008C`, `XL-010C`,
`XL-011C`, `XL-012C`, `XL-013C`, `XL-015C`, `XL-018C`,
`XL-019C`, `XL-020C`, `XL-023C`, `XL-026C`, `XL-037C`

</details>

### Earlier reporting decisions

| Entry | Earlier reports as of 22 December 2026 |
|---|---|
| S1 (`X44-0020-01`) | Report sent to `security@xenproject.org`. |
| S2 (`X44-0075-01`) | The tracker had published the evidence and the report was in the mail queue on 22 December. |
| Triage batches B1 to B4 | Reviewers had agreed where to send the reports. |

The [submissions index](../submissions.md) lists public tracker-linked issues and pull requests. It does not list mail-only reports or queued items.

### Batch 4 proofs published on 23 December 2026

Four proof summaries are public at tracker commit `95a4a5e8b8a4561424601d91434b1f2c2c580177`.

| Published proof | Qubes issue |
|---|---|
| [MSI-X device stays masked after guest teardown][b4-msix] | None filed |
| [Populate-on-demand cache reclaim delays other guests][b4-pod] | None filed |
| [Boot CPU lacks `BHI_DIS_S`][b4-bhi] | [QubesOS/qubes-issues#11448][b4-11448], `[sec:mid]`, `P: default` |
| [TSX stays enabled with `spec-ctrl=unpriv-mmio` and `smt=off`][b4-taa] | [QubesOS/qubes-issues#11449][b4-11449], `[sec:low]`, `P: minor` |

All four Batch 4 reports went to `security@xenproject.org` on 24 December. Each linked to the published proof and requested no embargo.

Separate Qubes fixes from the wider audit have merged. They are not fixes for the four Xen reports.

| Repository | Merged pull requests |
|---|---|
| `qubes-core-qrexec` | [#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256), [#262](https://github.com/QubesOS/qubes-core-qrexec/pull/262), [#263](https://github.com/QubesOS/qubes-core-qrexec/pull/263) |
| `qubes-core-agent-linux` | [#704](https://github.com/QubesOS/qubes-core-agent-linux/pull/704), [#710](https://github.com/QubesOS/qubes-core-agent-linux/pull/710) |
| `qubes-app-yubikey` | [#25](https://github.com/QubesOS/qubes-app-yubikey/pull/25) |
| `qvm-create-windows-qube` | [#102](https://github.com/QubesOS/qvm-create-windows-qube/pull/102) |

[b4-msix]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/95a4a5e8b8a4561424601d91434b1f2c2c580177/proofs/xenproject__xen__msix-disable-maskall-race/README.md
[b4-pod]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/95a4a5e8b8a4561424601d91434b1f2c2c580177/proofs/xenproject__xen__pod-decrease-reservation-drain/README.md
[b4-bhi]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/95a4a5e8b8a4561424601d91434b1f2c2c580177/proofs/xenproject__xen__bhi-boot-cpu-shadow-spec-ctrl/README.md
[b4-taa]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/95a4a5e8b8a4561424601d91434b1f2c2c580177/proofs/xenproject__xen__taa-tsx-unpriv-mmio-smt-off/README.md
[b4-11448]: https://github.com/QubesOS/qubes-issues/issues/11448
[b4-11449]: https://github.com/QubesOS/qubes-issues/issues/11449

### Xen reports sent on 24 December 2026

Proton’s `Sent` folder confirms 31/31 messages for B4 through B12 (0 held, 0 failed).

The audit sent 27/27 reports to `security@xenproject.org` and requested no embargo on any of them.

| Batch | Reports sent to Xen security |
|---|---:|
| B4 | 4 |
| B5 | 6 |
| B6 | 4 |
| B7 to B8 | 6 |
| B8 to B12 | 7 |

The audit sent 4/4 public bug reports to `xen-devel@lists.xenproject.org` without patches:

- `X43-0020-01`
- `X44-0147R-02`
- `X44-0219-03`
- `X44-0243-02`

### Qubes tracking tickets on 24 December 2026

The audit filed 12/12 tracking tickets for B4 through B12 in `QubesOS/qubes-issues`. Each ticket includes inline code snippets and links to the source at the exact commit SHA.

| Ticket | What the ticket tracks | Title tag | Priority | Xen report on 24 December |
|---|---|---|---|---|
| [#11448][b4-11448] | CPU 0 lacks `BHI_DIS_S` | `[sec:mid]` | `P: default` | Xen security |
| [#11449][b4-11449] | TSX stays enabled with `spec-ctrl=unpriv-mmio` and `smt=off` | `[sec:low]` | `P: minor` | Xen security |
| [#11450][xen-11450] | A locking race between `map_pirq` and PCI configuration writes | `[sec:low]` | `P: minor` | Public `xen-devel` |
| [#11451][xen-11451] | libxl uses freed memory when changing stubdom CD-ROM media on Xen 4.20 or later | `[sec:low]` | `P: minor` | Public `xen-devel` |
| [#11452][xen-11452] | A stubdom triggers a xenheap crash with `CONFIG_XENOPROF=y` on Qubes OS 4.3 | `[sec:low]` | `P: minor` | Xen 4.22.0 removed Xenoprof |
| [#11453][xen-11453] | Xen skips a TLB flush when the clock wraps | `[sec:low]` | `P: minor` | Xen security |
| [#11454][xen-11454] | Xen loses `MSR_SPEC_CTRL` after idle | `[sec:low]` | `P: minor` | Xen security |
| [#11455][xen-11455] | A guest retains access to a PCI device after detach | `[sec:low]` | `P: minor` | Xen security |
| [#11456][xen-11456] | Stale `DR6` state crosses domains | `[sec:low]` | `P: minor` | Xen security |
| [#11457][xen-11457] | libxl closes file descriptor 0 after a failed HVM soft reset | `[sec:low]` | `P: minor` | Xen security |
| [#11458][xen-11458] | x86 idle tracking leaves interrupt readers outside RCU | `[sec:low]` | `P: minor` | Xen security |
| [#11459][xen-11459] | Starting a secondary vCPU exposes `PKRU` across guests | `[sec:mid]` | `P: default` | Xen security |

Six tickets are borderline or fall below the strict Qubes Security Bulletin (QSB) threshold: [#11450][xen-11450] through [#11453][xen-11453], [#11457][xen-11457] and [#11458][xen-11458]. They await triage by maintainers and users.

The audit used the direct Batch API to polish eight tickets: [#11448][b4-11448], [#11449][b4-11449] and [#11453][xen-11453] through [#11458][xen-11458].

Tracker commit `95a4a5e8b` contains the four Batch 4 proof summaries above. Commit `475dac60d` contains the [Batch 7][b7-proof] and [Batch 12][b12-proof] proof summaries. The [xenoprof build-option proof][xenoprof-proof] was already public.

Cross-family reviewers finished routing 45/45 rows from B5 through B12 (`0ff400fe9`). Routing records where a report belongs, not whether anyone sent it or shipped a fix. All 17 non-security tracker notes are public in [the companion notes](xen-per-file-2026-12-notes.md) at `279024b3d`.

[xen-11450]: https://github.com/QubesOS/qubes-issues/issues/11450
[xen-11451]: https://github.com/QubesOS/qubes-issues/issues/11451
[xen-11452]: https://github.com/QubesOS/qubes-issues/issues/11452
[xen-11453]: https://github.com/QubesOS/qubes-issues/issues/11453
[xen-11454]: https://github.com/QubesOS/qubes-issues/issues/11454
[xen-11455]: https://github.com/QubesOS/qubes-issues/issues/11455
[xen-11456]: https://github.com/QubesOS/qubes-issues/issues/11456
[xen-11457]: https://github.com/QubesOS/qubes-issues/issues/11457
[xen-11458]: https://github.com/QubesOS/qubes-issues/issues/11458
[xen-11459]: https://github.com/QubesOS/qubes-issues/issues/11459
[b7-proof]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/475dac60de6ffdffb2a8ab00de91039183d9ee96/proofs/xenproject__xen__pirq-msi-list-race/README.md
[b12-proof]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/475dac60de6ffdffb2a8ab00de91039183d9ee96/proofs/xenproject__xen__libxl-disk-cd-eject-uaf/README.md
[xenoprof-proof]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1d6342d6687c7fdc95faac43b52794d3b74d147b/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/README.md

## Companion notes and test results

The [Xen audit notes](xen-per-file-2026-12-notes.md) cover non-security findings and explain the [XSA-511 correction](xen-per-file-2026-12-notes.md#tracker-corrections). These test pages overlap with the notes and include earlier work. They are not an index of the 69 findings.

- [HVM save and restore](../../proofs/xenproject__xen__hvm-mtrr-save-slot0/README.md)
- [x86 instruction emulation](../../proofs/xenproject__xen__x86emul-pextr-vpcmpestri/README.md)
- [AMD IOMMU interrupt remapping](../../proofs/xenproject__xen__amd-iommu-intremap-rid/README.md)
- [Console log timestamps](../../proofs/xenproject__xen__xenconsoled-shared-ts-flag/README.md)
- [MSI-X read-only range](../../proofs/xenproject__xen__msix-pba-longs-bytes/README.md)
- [HVM cache attributes](../../proofs/xenproject__xen__hvm-pinned-cacheattr-flush-on-err/README.md)
- [Concurrent HypFS reads](../../proofs/xenproject__xen__hypfs-shared-path-buffer/README.md)
- [vchan socket proxy](../../proofs/xenproject__xen__vchan-socket-proxy-read-size/README.md)

The audit retired its AMD IOMMU MSI report as a duplicate of [Stefano Stabellini’s 15 December 2026 patch on xen-devel](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01169.html). That patch does not cover the related HPET path.

<details>
<summary>Models used at each step</summary>

The model records distinguish the family that did the work from the intended routing. On 22 December, the collector grouped the 27 pending leads into 12 retries without recording the assigned models.

Opus is Claude Opus 5.5. Neon is Gemini 4 Neon. Carbon is Gemini 4 Carbon. Astra is GPT-6.3 Astra. Sol is GPT-6.2 Sol.

| Step | Recorded models |
|---|---|
| Tree assembly, scope, tools and calibration setup | Opus |
| Setup and tool review | Neon |
| Calibration finding | Neon |
| Calibration scoring and contamination check | Opus |
| Production first pass | Neon in the finder records |
| Source verification and clean-row spot checks | Opus and Neon |
| Lab work | Neon and Carbon, Opus on some retries |
| Triage and routing review | Opus, Neon, Carbon and Astra |
| Snapshot checks and report drafting | Sol |
| Report plan and prose review | Neon |
| B4 proof summaries and notification drafts | Sol, with earlier evidence and review credited on each proof page |
| B4 reporting status refresh | Sol |
| B5 to B12 cross-family routing review | Neon |
| B7 and B12 proof summaries | Sol, with earlier evidence and review credited on each proof page |
| Companion non-security notes | Sol |
| Initial 24 December reporting update | Sol |
| Wording of eight Qubes tickets | Claude Opus 5.5 via the direct Batch API |
| 24 December mail, ticket and C5 status | Astra |

The status update involved no new lab tests or human review.

</details>

## Final update (2026-12-24)

All 33 Xen wave emails are now sent and confirmed in Sent (29 no-embargo reports to `security@xenproject.org` and 4 patchless reports to `xen-devel@lists.xenproject.org`). The two additional `security@xenproject.org` reports sent on 2026-12-24 after line-by-line source verification (`r43` Xen 4.19.6 and `r44` Xen 4.22.0) and cross-family Gemini 4 Neon review cover:

- `x86/vmsi: add_msixtbl_entry does not check gtable page offset against hardware MSI-X table` (source-verified, not yet live-tested).
- `x86/msi: _pci_cleanup_msix releases adjacent fixmap before clearing adj_access_idx without RCU sync` (source-verified, not yet live-tested).

Remaining C5 lab-queue reconciliation across the 45 leads in the 15 pending lab directories: 30 already carry a `LAB` verdict or tracker note, 1 is a duplicate of the `X44-0179-01` clock-wrap report (`QubesOS/qubes-issues#11453`), 4 are recorded in `work/PRECHECK-XL-019N/LAB.md` (1 hardware-blocked, 2 policy-blocked, 1 partial), 2 are covered by existing mailed reports (`X44-0050-02` under `X44-0034-01`, `X44-0147-04` under `V-016-02`), 2 are the source-verified `vmsi.c`/`msi.c` reports above, 4 are hardware-blocked (1 Intel-only, 3 bare-metal IOMMU), and 2 DoS/race leads (`X44-0050-03`, `X44-0144-01`) remain untested in nested AMD-V KVM.

Written with AI assistance: GPT-6.3 Astra updated GPT-6.2 Sol’s report using Gemini 4 Neon and Gemini 4 Carbon records, and Claude Opus 5.5 polished eight tickets via the direct Batch API.
