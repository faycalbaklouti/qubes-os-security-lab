# XV-016 summary

All 25 leads raised across reviewer lanes `XF44-0146` through `XF44-0155` (chunks `X44-0146` through `X44-0155`; `XF44-0148` and `XF44-0151` raised none) have code-based verdicts in `VERIFY.md`: **0 `refuted`**, **12 `code-note`**, **5 `needs-lab`**, **0 `confirmed-source`**, and **8 `duplicate`**. Variant searches via `xenidx.py` (24 `similar` + 44 `query` runs in `xenidx-runs.txt`) added **4 new defect locations** in `VARIANTS.md` (**2 `needs-lab`**, **2 `code-note`**). Re-review of the 16 reproducibly sampled `clean` rows (`shuf -n 3 --random-source=<(yes 016)`) yielded **15/16 agreement (`93.75%`)**, catching one missed live security bug in `XF44-0147` (`_pci_cleanup_msix` / `EXP-U39-02` / tracker advisory 87), so `REDO.tsv` contains **1 redo (`XF44-0147`)**. All 10 `LEDGER.tsv` files pass `ledger_check.py` and all 10 `LEDGER.times` logs are spread across their sessions. Source review only: no tests run, no test code written, nothing posted or queued.

**Important model-family notice for the orchestrator:** This lane was configured for `anthropic/claude-opus-5-5` (max), which ran 50 `toolUse` turns during setup, skill loading, reviewer-file fetching, and initial reading of `X44-0146`/`X44-0147` before Anthropic safeguards stopped the session with 4 `error` stops. Per the refusal-fallback chain, the verification pass ran on `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`), which independently verified all 25 leads directly from `r44`, `r43`, `dev-qubes` `119f9b8f47`, `xsa-history.tsv`, and the tracker (reading only finder `## LEAD` header lines, not their bodies), executed all 68 `xenidx` searches, verified all 4 variants, re-reviewed all 16 sampled clean rows, audited all 10 ledgers/timestamps, and wrote all deliverables.
- Reviewer lanes `XF44-0146`, `XF44-0148`, `XF44-0150`, `XF44-0151`, `XF44-0152`, `XF44-0153`, `XF44-0154`, and `XF44-0155` ran exclusively on Gemini (`gemini-4-neon` / `gemini-4-carbon`), so for those 8 lanes this pass is a fresh independent **same-family** review rather than cross-family verification; any `needs-lab` leads forwarded to lab testing or reporting still need a cross-family review before submission.
- Reviewer lane `XF44-0147` fell back mid-session to `ai-gateway-anthropic/claude-opus-5-5` (41 `toolUse` turns: rows 18–46 including `_pci_cleanup_msix`, plus leads `01`, `02`, `03`, `05`, `06`), and `XF44-0149` fell back to `ai-gateway-anthropic/claude-opus-5-5` (13 `toolUse` turns) at the end; for those portions, this Gemini 4 Neon pass **is** cross-family (and caught `XF44-0147`'s Opus-reviewed `_pci_cleanup_msix` miss).

## Verdicts across the 25 leads

| Verdict | Count | Leads |
|---|---:|---|
| `refuted` | 0 | |
| `code-note` | 12 | `X44-0146-04`, `X44-0147-06`, `X44-0147-07`, `X44-0149-01`, `X44-0150-01`, `X44-0152-01` (fixed in `dev-qubes` `db85cf0d08`), `X44-0152-02`, `X44-0153-02` (fixed in `dev-qubes` `847d34f232`), `X44-0153-03`, `X44-0153-04`, `X44-0154-02`, `X44-0154-03` |
| `needs-lab` | 5 | `X44-0146-01`, `X44-0147-04`, `X44-0153-01`, `X44-0154-01`, `X44-0155-01` |
| `confirmed-source` | 0 | |
| `duplicate` | 8 | `X44-0146-02` (`X44-0011-02` / `XV-002` / `staging` `3b5ad9efd286`), `X44-0146-03` (`EXP-U39-03`), `X44-0147-01` (`EXP-U39-04`), `X44-0147-02` (`EXP-U39-03`), `X44-0147-03` (advisory `85` / `EXP-U39-08` / `EXP-U55-01` / `X44-0011-03`), `X44-0147-05` (`EXP-U39-07`), `X44-0155-02` (`X44-0154-02`), `X44-0155-03` (`X44-0154-03`) |

| Lane | Chunk | Leads | Breakdown |
|---|---|---:|---|
| `XF44-0146` | `X44-0146` | 4 | 1 `needs-lab`, 1 `code-note`, 2 `duplicate` |
| `XF44-0147` | `X44-0147` | 7 | 1 `needs-lab`, 2 `code-note`, 4 `duplicate` |
| `XF44-0148` | `X44-0148` | 0 | no leads raised |
| `XF44-0149` | `X44-0149` | 1 | 1 `code-note` |
| `XF44-0150` | `X44-0150` | 1 | 1 `code-note` |
| `XF44-0151` | `X44-0151` | 0 | no leads raised |
| `XF44-0152` | `X44-0152` | 2 | 2 `code-note` |
| `XF44-0153` | `X44-0153` | 4 | 1 `needs-lab`, 3 `code-note` |
| `XF44-0154` | `X44-0154` | 3 | 1 `needs-lab`, 2 `code-note` |
| `XF44-0155` | `X44-0155` | 3 | 1 `needs-lab`, 2 `duplicate` |

## Items marked `needs-lab` (5 leads + 2 variants)

1. **`X44-0146-01` (`xen/arch/x86/irq.c:3003, 2199, 2967, 1343`):** `allocate_pirq()` and `map_domain_pirq()` accept `pirq == 0`, colliding with `domain_irq_to_pirq()`'s `0` unmapped sentinel (`irq.h:211-214`). A PV stub domain (`XSM_DM_PRIV`, holding GSI mapping/permission from `libxl_pci.c:1395-1413`) can map a GSI to `pirq 0` and then to a second `pirq P > 0`; unmapping `pirq 0` deletes `d->arch.irq_pirq[irq]` (`irq.c:1356`), and unmapping `pirq P` calls `radix_tree_replace_slot(NULL, ...)` (`irq.c:1346-1348`), crashing Xen at VA `0x0`. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
2. **`X44-0147-04` (`xen/arch/x86/msi.c:315-386`) and variant `V-016-02` (`xen/arch/x86/msi.c:1120-1154`):** `msi_set_mask_bit()` updates per-device `pdev->msix->host_maskall` and `msix_control_reg(pos)` (and Multi-MSI `entry->msi.mpos`) under only per-vector `desc->lock`, and `__pci_disable_msix()` updates the same fields without `desc->lock` at all (`unmap_domain_pirq()` calls `pci_disable_msi()` before locking `desc->lock`). A >=2-vCPU HVM passthrough guest (`sys-net`/`sys-usb` default) racing `msixtbl_write()` across sibling vectors against MSI-X Enable / Memory Enable toggles can leak `host_maskall = 1` persistently (breaking subsequent reassignment with `-EBUSY`) or overwrite a protective `host_maskall = 1` back to `0`. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
3. **`X44-0153-01` (`xen/drivers/passthrough/amd/iommu_cmd.c:57-101`) and variant `V-016-01` (`xen/drivers/passthrough/vtd/qinval.c:153-214`):** both AMD-Vi `flush_command_buffer()` and Intel VT-d `queue_invalidate_wait()` poll a single per-CPU `poll_slot` (`0`/`1`) with interrupts enabled while hard IRQs on the same pCPU can re-enter them via `do_IRQ() -> move_native_irq() -> set_msi_affinity()/set_ioapic_affinity_irq() -> amd_iommu_flush_intremap() / iommu_flush_iec_index()`. Nested completion can satisfy the wrong waiter early (returning before DMA IOTLB invalidation finishes, risking cross-domain DMA UAF, or before IRTE invalidation finishes) and leave a stray in-flight completion write. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
4. **`X44-0154-01` (`xen/drivers/passthrough/amd/iommu_init.c:550-628`):** on AMD-Vi, every `IOMMU_EVENT_IO_PAGE_FAULT` from a driver domain's passed-through PCIe device triggers un-ratelimited `printk(XENLOG_ERR ...)` (unlike VT-d's `XENLOG_G_WARNING`), an `O(ivrs_bdf_entries)` scan calling `pci_check_disable_device()`, and unbounded `iommu_read_log()` / `amd_iommu_irq_tasklet` rescheduling while the driver domain can re-enable `PCI_COMMAND_MASTER` or pace faults past the 10 ms decay window. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
5. **`X44-0155-01` (`xen/drivers/passthrough/amd/iommu_init.c:1580-1593`):** `amd_iommu_suspend()` unconditionally calls `disable_iommu()` (`IommuEn = 0`), ignoring `force_iommu` (which `xen/arch/x86/apic.c:844-845` sets to `1` automatically on modern x2APIC systems, and which Intel VT-d `vtd_suspend()` honors at `vtd/iommu.c:2979`). During routine S3/S5 suspend (or a `lapic_suspend()` rollback), passed-through PCIe devices remain powered (`xen-pciback` leaves `pm_suspend == 0` by default) and can DMA-write arbitrary physical host/Xen/dom0 RAM with translation disabled. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.

## Notable `code-note` findings for Qubes/upstream tracking

- **Unbackported upstream fixes in `dev-qubes` missing from `r43` and `r44`:** `X44-0152-01` (`db85cf0d08a3`, IVMD `READ`/`WRITE` flag swap — maps firmware read-only IVMDs writable) and `X44-0153-02` (`847d34f23291`, ATS IOTLB `S_FLAG_MASK` passed as shift).
- **AMD S3 resume blockers (`X44-0154-02`, `X44-0154-03`):** `enable_iommu()` deterministically self-deadlocks on `iommu->lock` via `set_x2apic_affinity()` on AMD x2APIC S3 resume, and `set_iommu_{command_buffer,event_log,ppr_log}_control()` resets hardware ring pointers to `0` without resetting software `cmd_buffer.tail` / `event_log.head` / `ppr_log.head`. Both remain unfixed in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.

## Clean-row sample, ledger gate, and `LEDGER.times`

Sampled reproducibly per lane with `shuf -n 3 --random-source=<(yes 016)` on `verdict == "clean"` rows:

| Lane | Total rows | Clean rows | Sampled functions | Agree | `ledger_check.py` | `LEDGER.times` (rows / distinct ts / span) | `LEDGER.tsv` sha256 |
|---|---:|---:|---|---:|---|---|---|
| `XF44-0146` | 2 | 0 | *(none: 2 lead)* | 0/0 | `OK X44-0146 rows=2` | 2 / 2 / 9.97 min | `2dd15dc9459439a585a40fbb37ee7dce4cb136e1db8dc97a129074f18b311970` |
| `XF44-0147` | 46 | 29 | `pci_disable_msi`, `alloc_msi_entry`, `_pci_cleanup_msix` | 2/3 | `OK X44-0147 rows=46` | 46 / 32 / 20.23 min | `50f3f5b88edfaf2e80ea5239905abe0ee9aea0eef9bf2f132f31fdc81bb79737` |
| `XF44-0148` | 2 | 0 | *(none: 2 unreachable)* | 0/0 | `OK X44-0148 rows=2` | 2 / 2 / 0.60 min | `f3c7258b5ba3de5a08eaff8b798ae961ef29ebed2e2488f1cdf4264db730cf08` |
| `XF44-0149` | 25 | 1 | `watchdog_disable` | 1/1 | `OK X44-0149 rows=25` | 25 / 25 / 15.42 min | `64ead7d884df928aab3190a290d327b8a26793028a2f76061329d4a184ebe80` |
| `XF44-0150` | 5 | 2 | `irq_actor_none`, `irq_startup_none` | 2/2 | `OK X44-0150 rows=5` | 5 / 5 / 1.55 min | `90d1bf7b4f0905fd657ce27a94ea8925d1dee5d6bd7c1cfa9ee59072b7e3c0ef` |
| `XF44-0151` | 11 | 4 | `iommu_has_cap`, `set_field_in_reg_u32`, `iommu_get_devid_from_cmd` | 3/3 | `OK X44-0151 rows=11` | 11 / 11 / 13.75 min | `34dbd4ca82ff44f832ba730fa3bb42e070759c2b6476fbf8a4753a5ed1607cee` |
| `XF44-0152` | 37 | 0 | *(none: 2 lead, 35 unreachable)* | 0/0 | `OK X44-0152 rows=37` | 37 / 37 / 11.22 min | `8ea29bf7dab177dee3dc0b6bc735080a1afcf8f3e2d42e665ed1676a7af5603a` |
| `XF44-0153` | 19 | 9 | `amd_iommu_flush_all_pages`, `amd_iommu_flush_intremap`, `invalidate_iommu_pages` | 3/3 | `OK X44-0153 rows=19` | 19 / 19 / 13.15 min | `077521dc9b95d858890b99b98c31fe9fa5e8cd519b442adf0c6b26fabc409e7d` |
| `XF44-0154` | 55 | 11 | `iommu_check_ppr_log`, `iommu_reset_log`, `iommu_msi_ack` | 3/3 | `OK X44-0154 rows=55` | 55 / 8 / 8.45 min | `e7ac07e49ccf361b12dd9842a982b917cffc5c4bb9cb20f115c64b29d8283bce` |
| `XF44-0155` | 8 | 1 | `amd_iommu_crash_shutdown` | 1/1 | `OK X44-0155 rows=8` | 8 / 8 / 6.60 min | `cc311a219f04d04040cd04b5c506066a2ca5acecdfb961fa1432282849edeb6a` |

Overall sample agreement: **15 / 16 (`93.75%`)**. `REDO.tsv` has **1 row** (`XF44-0147`, `_pci_cleanup_msix`).

## Model record (from transcripts)

From `/srv/lanes/XV-016/out.jsonl` (`message_end` events) and `/srv/lanes/XF44-0146..0155/out.jsonl`:

| Step | Model |
|---|---|
| Reviewer lanes `XF44-0146`, `0148`, `0150`–`0155` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) and Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`, retry fallback on `0146`, `0148`, `0151`) |
| Reviewer lanes `XF44-0147`, `0149` | Gemini 4 Carbon (`42` and `39` `toolUse` turns), then Claude Opus 5.5 (`ai-gateway-anthropic/claude-opus-5-5`, `41` and `13` `toolUse` turns after fallback) |
| `XV-016` setup, skill loading (`qubes-code-quality/references/repos/xen.md`), reviewer-file copying, initial reading of `X44-0146`/`X44-0147` | `anthropic/claude-opus-5-5` (50 `toolUse` turns, followed by 4 safeguard `error` stops) |
| `XV-016` complete source verification of all 25 leads, `r43`/`dev-qubes`/XSA/tracker checks, 68 `xenidx` searches and 4 verified variants, 16 clean-row spot checks, ledger/timing audits, and all deliverables (`VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `NOTES.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`, refusal fallback) |
| Variant similarity ranking | Local `xenidx.py` index (`Qwen/Qwen3-Embedding-0.6B`, no API) |
