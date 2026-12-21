# Summary — Chunk X44-0154 (`xen/drivers/passthrough/amd/iommu_init.c:1-1500`)

## Counts
- Tree: `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` 4.22.0-1)
- Functions reviewed: `55` (`LEDGER.tsv` validated by `ledger_check.py`: `OK X44-0154 rows=55`)
  - `clean`: `11`
  - `lead`: `7` functions covering `3` distinct defects (`X44-0154-01`, `X44-0154-02`, `X44-0154-03`)
  - `unreachable`: `37`
  - `not-built`: `0` (all 55 functions have `built=yes`)

## Leads by confidence

1. **LEAD X44-0154-01** (`xen/drivers/passthrough/amd/iommu_init.c:558`, functions `parse_event_log_entry`, `iommu_check_event_log`, `do_amd_iommu_irq`)
   - Summary: Driver-domain DMA fault storm causes un-ratelimited `XENLOG_ERR` console flooding, unpreempted `O(ivrs_bdf_entries)` per-fault `radix_tree_lookup` scans under `log->lock`, fault-throttling bypass (skipped for non-page-fault events and undoable via `xen-pciback` `PCI_COMMAND_MASTER` toggling), and `DECLARE_SOFTIRQ_TASKLET` self-rescheduling livelock in `__do_softirq()`.
   - Confidence: `defect: high`, `trigger under Qubes defaults: medium` (driver domain `sys-net`/`sys-usb` on AMD host; Qubes default `console=none` avoids serial stalls).
   - Upstream / `r43`: Present in `r44`, `r43`, and newest upstream `xen` (`dev-qubes` / 4.23-unstable).

2. **LEAD X44-0154-02** (`xen/drivers/passthrough/amd/iommu_init.c:884`, function `enable_iommu`)
   - Summary: Deterministic self-deadlock on ACPI S3 resume on AMD x2APIC systems (`enable_iommu()` acquires non-recursive `iommu->lock` at line 858, acquires `desc->lock` at line 880 in inverted order, and calls `set_x2apic_affinity()` at line 884 which re-acquires `iommu->lock` at line 509).
   - Confidence: `defect: high`, `trigger under Qubes defaults: low` (dom0-only clear bug — only trusted dom0 triggers ACPI S3 suspend/resume, not an untrusted guest; hangs unconditionally when dom0 suspends/resumes an AMD x2APIC host).
   - Upstream / `r43`: Present in `r44`, `r43`, and newest upstream `xen`.

3. **LEAD X44-0154-03** (`xen/drivers/passthrough/amd/iommu_init.c:201`, functions `set_iommu_command_buffer_control`, `set_iommu_event_log_control`, `set_iommu_ppr_log_control`)
   - Summary: S3 resume zeroes hardware MMIO HEAD/TAIL registers for the Command Buffer, Event Log, and PPR Log without resetting software `cmd_buffer.tail`, `event_log.head`, or `ppr_log.head` to `0`, causing an infinite spin-loop hang in `send_iommu_command()` when pre-suspend `cmd_buffer.tail == cmd_buffer.size - 16`, stale command replay otherwise, and 1 ms spin stalls plus silent post-resume fault loss when a driver domain advanced `event_log.head` before S3.
   - Confidence: `defect: high`, `trigger under Qubes defaults: low` (requires dom0 S3 suspend/resume; driver domains can deterministically set up post-resume event-log loss/stalls prior to S3).
   - Upstream / `r43`: Present in `r44`, `r43`, and newest upstream `xen`.

## Scope and known duplicates
- `scope.tsv` class `G` is accurate: 16 functions are runtime reachable from driver/stub domains (Event/PPR IRQ/log handling, IOMMU MSI callbacks, `get_ivrs_mappings()`), while 39 functions are boot/dom0-only (37 `unreachable` + 2 dom0 S3 `lead` functions).
- Known duplicate in `r44` (not opened as a new lead): XSA-524 (`CVE-2024-21963`, commits `d7378932b1fc` + `ab77da87e9`) is missing from `r44` (`dt_alloc_size` lines 949-953 and lines 83-85, 1092-1094, 1258) but already present in `r43` (`0503-xsa524.patch`), upstream `xen`, and tracked/patched in `EXP-U16` (`/srv/qubes-lab/tracker/work/EXP-U16-ver/proof/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/`).
- Previously dropped issue in tracker: `H2-public-fixes/verdicts.json` (`s1/0013`) already evaluated and dropped `code == 0` underflow in `parse_event_log_entry` (line 547) because `iommu_read_log` waits for `code != 0` at lines 326-336.

## Model record
- All steps in this session (chunk source review, caller/input tracing, 12-class bug audit, upstream/`r43`/tracker duplicate checks, `xenidx.py` variant checks, and deliverable authoring) were performed by `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; verified from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0154--/2026-12-21T02-53-33-943Z_01a29684-c777-74e5-b69c-8d9e00615fd6.jsonl`, 100% of assistant turns, no refusal fallback).
