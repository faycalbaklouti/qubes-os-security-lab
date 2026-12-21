# Summary — Chunk X43-0050 (`xen/drivers/passthrough/amd/iommu_init.c:1-1475`)

## Counts
- Tree: `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9, including patch `503` / XSA-524)
- Functions reviewed: `55` (`LEDGER.tsv` validated by `ledger_check.py`: `OK X43-0050 rows=55`)
  - `clean`: `11`
  - `lead`: `8` functions covering `3` distinct defects (`X43-0050-01`, `X43-0050-02`, `X43-0050-03`)
  - `unreachable`: `36`
  - `not-built`: `0` (all 55 functions have `built=yes`)

## Leads by confidence

1. **LEAD X43-0050-01** (`xen/drivers/passthrough/amd/iommu_init.c:572`, functions `parse_event_log_entry`, `iommu_check_event_log`, `do_amd_iommu_irq`)
   - Summary: Driver-domain DMA fault storm triggers un-ratelimited `XENLOG_ERR` console flooding, unpreempted `O(ivrs_bdf_entries)` per-fault `radix_tree_lookup` scans under `log->lock`, incomplete fault throttling (missing on non-page-fault events and bypassable via `xen-pciback` `PCI_COMMAND_MASTER` toggling), and unbounded `DECLARE_SOFTIRQ_TASKLET` self-rescheduling in `__do_softirq()` (plus unlocked DTE/PT walk if non-default `iommu=verbose` is enabled).
   - Confidence: `defect: high`, `trigger under Qubes defaults: medium` (driver domain `sys-net`/`sys-usb` on AMD hosts; default `console=none` avoids serial stalls).
   - Duplicates / `r44`: Present in `r43`, `r44`, and newest upstream `xen` (`119f9b8f47`); also recorded for `r44` in `XF44-0154` (`LEAD X44-0154-01`).

2. **LEAD X43-0050-02** (`xen/drivers/passthrough/amd/iommu_init.c:899`, functions `enable_iommu`, `set_x2apic_affinity`)
   - Summary: Deterministic self-deadlock on ACPI S3 resume on AMD x2APIC systems (`enable_iommu()` acquires non-recursive `iommu->lock` at `873`, acquires `desc->lock` at `895` inverting `desc->lock -> iommu->lock`, and calls `set_x2apic_affinity(desc, NULL)` at `899`, which re-acquires `iommu->lock` at `523`). Also notes `r43`-specific stray `amd_iommu_msi_enable()` at line `911` (writes `PCI_COMMAND` when `int_cap_xt_en=1` and `pos=MSI_TYPE_IOMMU=2`, already fixed upstream in `83187a21fd` / `r44`).
   - Confidence: `defect: high`, `trigger under Qubes defaults: low` (dom0-only clear bug; not attacker-triggerable).
   - Duplicates / `r44`: Self-deadlock present in `r43`, `r44`, and newest upstream `xen`; also recorded for `r44` in `XF44-0154` (`LEAD X44-0154-02`) and `XF44-0155` (`LEAD X44-0155-02`).

3. **LEAD X43-0050-03** (`xen/drivers/passthrough/amd/iommu_init.c:216`, functions `set_iommu_command_buffer_control`, `set_iommu_event_log_control`, `set_iommu_ppr_log_control`)
   - Summary: ACPI S3 resume zeroes hardware MMIO HEAD/TAIL registers for the Command Buffer, Event Log, and PPR Log without resetting software `cmd_buffer.tail`, `event_log.head`, or `ppr_log.head` to `0`, causing an infinite spin-loop host hang in `send_iommu_command()` when `cmd_buffer.tail == cmd_buffer.size - 16`, stale command replay otherwise, and 1 ms spin stalls plus silent post-resume fault suppression when a driver domain advanced `event_log.head` prior to S3.
   - Confidence: `defect: high`, `trigger under Qubes defaults: low` (requires dom0 S3 suspend/resume; driver domains can deterministically set up post-resume event-log suppression prior to S3).
   - Duplicates / `r44`: Present in `r43`, `r44`, and newest upstream `xen`; also recorded for `r44` in `XF44-0154` (`LEAD X44-0154-03`) and `XF44-0155` (`LEAD X44-0155-03`).

## Scope check and `r43` patch `503` (XSA-524) verification
- `scope.tsv` class `G` is accurate for `iommu_init.c` as a whole: 16 functions in lines `1-1475` are runtime reachable from driver/stub domains (Event/PPR IRQ & log processing, IOMMU MSI IRQ callbacks, and `get_ivrs_mappings()`), while 39 functions are boot or dom0-only (`36` `unreachable` plus `3` dom0-S3 `lead` functions: `enable_iommu`, `set_x2apic_affinity`, `set_iommu_command_buffer_control`). Note that `scope.tsv`'s note mentions "EOI and MSI-X table writes from the qube", which apply to `iommu_intr.c` rather than `iommu_init.c`; `iommu_init.c` itself is reached by device DMA/interrupt faults and `get_ivrs_mappings()` lookups.
- Qubes `release4.3` patch `503` (`0503-AMD-IOMMU-allocate-at-least-one-spare-device-table-e.patch`, CVE-2024-21963 / XSA-524, touching `register_iommu_dev_table_in_mmio_space`, `dt_alloc_size`, `amd_iommu_init_one`, and `amd_iommu_setup_device_table`) was audited line by line and confirmed complete: it includes the `ab77da87e9` `PFN_UP(...) - 1` `DevTabSize` fix, allocates at least one spare page/entry when `nr < 65536`, keeps `dev_table.entries = ivrs_bdf_entries`, and prefills spare DTEs with `{ .v = true, .rsvd = 3 }`.
- Two upstream-fixed boot/S3 cleanliness diffs in `r43` vs `r44` were checked: `map_iommu_mmio_region()` (`45-55`) zeroes the entire 16 KB MMIO region at boot (fixed upstream in `bdb30883f3`), and `enable_iommu()` (`911`) has a stray `amd_iommu_msi_enable()` call (fixed upstream in `83187a21fd`, noted under `X43-0050-02`). Neither is guest-triggerable.

## Model record
- All steps in this session (chunk source reading, caller/input tracing, `LEDGER.tsv` authoring, 12-class bug checklist, upstream/`r44`/tracker duplicate searches, `xenidx.py` variant checks, and deliverable writing) were performed by `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; verified from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF43-0050--/2026-12-21T05-44-34-465Z_01a29721-57a1-7d67-aa2d-95b59cca76e9.jsonl`, 100% of assistant turns, no refusal fallback).
