# XV-017 summary: second review of Xen chunks X44-0156 to X44-0165

I checked all 43 leads from the Gemini 4 Neon reviewer lanes XF44-0156 to XF44-0165 against the r44 code, their callers, dev-qubes (QubesOS/xen `119f9b8f47`), the r43 tree, the XSA history and earlier tracker and lane records. VERIFY.md has the verdict lines first and the reasoning with file:line after them. I ran no tests and wrote no test code.

## Verdicts

| Verdict | Leads | Lead ids |
|---|---:|---|
| refuted | 10 | 0156-04, 0157-03, 0157-05, 0158-03, 0158-04, 0158-05, 0159-03, 0159-04, 0159-05, 0159-06 |
| code-note | 14 | 0156-03, 0157-01, 0158-02, 0159-07, 0160-02 to 0160-06, 0163-02, 0164-01, 0165-01, 0165-02, 0165-04 |
| needs-lab | 6 | 0157-02, 0157-06, 0158-01, 0160-01, 0163-03, 0164-03 |
| confirmed-source | 2 | 0159-01, 0159-02 |
| duplicate | 11 | 0156-01, 0156-02, 0157-04, 0157-07, 0161-01, 0162-01, 0162-02, 0163-01, 0164-02, 0165-03, 0165-05 |
| total | 43 | |

Why most were refuted: five ATS leads need `ats=1`, which is off by default and documented as unsafe. `amd_iommu_print_entries()` runs only with `iommu=verbose`. `untrusted_msi` matters only for 32-bit PV, which the Qubes build leaves out. No caller passes `IOMMUF_preempt` to `iommu_unmap()`. Coalescing past the 1 GiB page size needs 512 GiB of contiguous memory in one domain. Most code-notes are dom0-only paths: PCI add and remove races, a phantom-function double free, and context rollback errors.

The two confirmed-source items are low-impact disclosures that need no test. First, `XEN_DOMCTL_get_device_group` reveals which domains exist without an IOMMU context, which undoes the June 2026 hiding of domain existence from domctl callers. Second, `XENMEM_reserved_device_memory_map` hands host RMRR and IVMD ranges to any guest. Neither exposes another domain's data.

Duplicates point to tracker patches s1-xen-boot/0001, 0003 and 0004, EXP-U39-01, EXP-U39-03 and EXP-U39-06, XSA-537 (tracker advisory 80), and other leads in this set.

## Needs-lab items and what they need

| Item | What a test must show | Hardware |
|---|---|---|
| X44-0157-02 | Time per `XENMEM_reserved_device_memory_map` call from a PVH qube, and delay caused to other domains | AMD host (amd1bm) |
| X44-0157-06 | AMD quarantine tables lack the device's IVMD unity ranges; DMA into them faults during quarantine | AMD host with an IVMD device, or `ivmd=`; QEMU's amd-iommu rejected `ivmd=` in EXP-U39-06 |
| X44-0158-01 | Shared IRT under two locks after the IVRS-missing-function copy | AMD host whose IVRS omits a function (rare) |
| X44-0160-01 | No fault throttling for phantom requester IDs 2/4/6 (stride 1) or 4 (stride 2) | device that emits phantom requester IDs |
| X44-0163-03 | Two devices given the same VT-d IRTE while a multi-vector MSI is half set up | VT-d host or nested VT-d lab, a stub domain issuing MULTI_MSI |
| X44-0164-03 with V-017-03 | A qube's unthrottled DMA faults keep one CPU in the VT-d fault tasklet | VT-d host with a conventional PCI device behind a PCIe-to-PCI bridge |

STATUS counts 7 needs-lab: the 6 leads above plus variant V-017-03.

## Variants

VARIANTS.md lists 10 new locations from 28 `similar` runs and 56 queries: 1 needs-lab (V-017-03), 7 code-notes and 2 refuted.

- V-017-01 and V-017-02 are the VT-d and `ioapic_guest_write()` forms of X44-0156-03 (dom0 only).
- V-017-04 to V-017-08 are other domctls that return target-dependent errors before their XSM check (`set_target`, vm_event `GET_VERSION`, `bind_pt_irq`, `unbind_pt_irq`, `ioport_mapping`). Memory ops already give any guest the same information, so these are hardening notes.

## Sample of clean rows

I drew 3 clean rows per lane with `shuf -n 3 --random-source=<(yes 017)`, 24 rows in all, and agree with all 24 (SPOTCHECK.tsv). XF44-0161 and XF44-0165 have no clean rows; their "unreachable" reasons match the code.

One dom0-only note from the sample: in `iommu_pde_from_dfn()`, a superpage entry pointing at MFN 0 would be walked as a page table (amd/iommu_map.c:306). Guests never own MFN 0, so it needs no redo.

## Ledger checks

- `ledger_check.py` printed `OK` for all ten ledgers.
- LEDGER.times has one line per function in every lane.
  - XF44-0156, 0158, 0159, 0161 and 0165 wrote each row at its own time.
  - XF44-0157, 0160, 0163 and 0164 wrote rows in bursts, but spread over 7 to 17 minutes of their sessions.
  - XF44-0162 wrote all 40 rows within 5 min 23 s of a 16-minute session, at 7 distinct times. I read "a few minutes" as under 6 minutes, so REDO.tsv names only XF44-0162, with the reason `ledger written in one go`.

## Corrections and observations for other records

- Tracker patch s1-xen-boot/0004 (RMRR scope read) says the loop is reached only at boot or from dom0. Any guest also reaches it, through `XENMEM_reserved_device_memory_map`. The effect is still nil: a 2-byte read inside the heap whose value is discarded.
- EXP-U39/covered-clean.md (a 4.19 review) lists as clean several functions that now carry leads: `update_intremap_entry_from_msi_msg`, `amd_iommu_reserve_domain_unity_*` and `queue_free_pt`.
- Outside these chunks, dev-qubes has fixes that r44 (qubes-vmm-xen `main` 9b0525d) lacks:
  - XSA-537, the add_to_physmap IOTLB flush;
  - XSA-524 / CVE-2024-21963, d7378932b1, a spare AMD device-table entry;
  - the swapped IVMD read/write permissions, db85cf0d08;
  - the IOTLB invalidation size flag, 847d34f232, which matters only with ATS.
  The tracker already records the R4.4 XSA gap in `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/`, and its stable-4.22 comparison lists the IVMD fix. I queued nothing.

## Model record

| Step | Model |
|---|---|
| Lead verification (reach, defect, effect, newer code, earlier reports) | Claude Opus 5.5 (anthropic/claude-opus-5-5) |
| Variant search and review | Claude Opus 5.5 |
| Clean-row sample review | Claude Opus 5.5 |
| Ledger gate and timing check | Claude Opus 5.5 (tools: ledger_check.py, shuf) |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, this summary | Claude Opus 5.5 |

Source: the lane transcript `/srv/lanes/XV-017/out.jsonl` records anthropic/claude-opus-5-5 for all 303 assistant message records, and the session file for all 76. No refusal-fallback model answered. The leads themselves came from Gemini 4 Neon lanes, so this review is from another model family.

## Hosts and records

- aws2 `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636: source reads of the r44 and r43 trees, xenidx runs, ledger checks.
- Lab host aws, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88: reviewer lane files, dev-qubes and qubes-vmm-xen history, tracker searches, this lane dir.
- Raw variant output: `variants/V01.txt` to `V28.txt`. Copied ledgers and samples: `ledgers/`.
- Nothing was posted, mailed or queued, no subagents were started, and the reviewers' files were not edited.
