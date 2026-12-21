# Bug-Class Checklist — Chunk X44-0154 (`xen/drivers/passthrough/amd/iommu_init.c:1-1500`, tree `r44`)

Scope note cross-check against `scope.tsv`:
- `scope.tsv` assigns class `G` to `xen/drivers/passthrough/amd/iommu_init.c` with note: *"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device."*
- Class `G` is accurate: 16 of the 55 functions in lines 1-1500 execute at runtime in paths reachable by driver domains (`sys-net`/`sys-usb`) or stub domains — specifically AMD-Vi event/PPR interrupt and log handling (`iommu_interrupt_handler`, `do_amd_iommu_irq`, `iommu_check_event_log`, `iommu_check_ppr_log`, `iommu_read_log`, `iommu_reset_log`, `parse_event_log_entry`, `parse_ppr_log_entry`, `set_iommu_event_log_control`, `set_iommu_ppr_log_control`), the IOMMU's own non-maskable MSI IRQ callbacks (`amd_iommu_msi_enable`, `iommu_msi_mask`, `iommu_msi_unmask`, `iommu_msi_ack`, `iommu_msi_end`), and `get_ivrs_mappings()` (called from `iommu_intr.c` during stubdom/guest MSI/MSI-X remapping updates and `pci_amd_iommu.c` device lookups).
- The remaining 39 functions are `__init` boot-only, boot-error cleanup, dom0-only S3 suspend/resume/crash-shutdown, or dom0/console debug keyhandler (`'V'`) helpers. `iommu_init.c` itself does not implement IOMMU page-table mapping (`iommu_map.c`) or guest EOI/MSI-X table emulation directly.

---

## (a) Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `register_iommu_dev_table_in_mmio_space` (70-91), `register_iommu_cmd_buffer_in_mmio_space` (93-119), `register_iommu_event_log_in_mmio_space` (121-147), `register_iommu_ppr_log_in_mmio_space` (149-175), `register_iommu_exclusion_range` (212-248): all compute register fields from boot-time Xen allocations or ACPI IVRS fields (`ivrs_bdf_entries <= 0x10000`, ring sizes power-of-2 pages). Note: `r44` lacks the XSA-524 (`CVE-2024-21963`) spare DTE entry in `dt_alloc_size` (949-953) / lines 83-85, 1092-1094, 1258; see class (l) (already tracked in `EXP-U16`).
- Checked `iommu_read_log` (288-355): `tail` is read from MMIO masked by `IOMMU_RING_BUFFER_PTR_MASK` (`0x0007FFF0U`, 16-byte aligned, wrapped by hardware at `EventLen`/`PprLen`); `log->head` increments by `entry_size` (16) and wraps at `log->size` (8192).
- Checked `parse_event_log_entry` (526-584):
  - `code` (4-bit field, `0..15`) is checked with `if ( code <= ARRAY_SIZE(event_str) ) code_str = event_str[code - 1];` (547-548) without `code > 0`. `iommu_read_log` (326-336) guarantees `code != 0` before calling `parse_func`, and hardware does not overwrite unconsumed entries before `head` advances (line 348); previously evaluated and dropped in tracker `H2-public-fixes/verdicts.json` (`s1/0013`).
  - `device_id` (16-bit) passed to `amd_iommu_print_entries` when `iommu_verbose` is set (573-574; off by default in Qubes): hardware only logs `IO_PAGE_FAULT` (`code == 2`) for DTEs within `DevTabSize`; out-of-range DeviceIDs log `ILLEGAL_DEV_TABLE_ENTRY` (`code == 1`).
  - Per-fault BDF scan `for ( bdf = 0; bdf < ivrs_bdf_entries; bdf++ )` (576-579) is bounded to `ivrs_bdf_entries` (matching `get_dma_requestor_id`'s `BUG_ON`), but executes up to 65,536 `radix_tree_lookup` calls per fault entry without preemption (up to 511 entries per `iommu_read_log` call).
- Checked `parse_ppr_log_entry` (630-642): `device_id` is `uint16_t`, passed to `pci_get_real_pdev`.
- Checked `allocate_cmd_buffer` (1005-1033): `BUILD_BUG_ON` guards on `CONFIG_NR_CPUS * 2` and `sizeof(cmd_entry_t)`.
- Checked `get_ivrs_mappings` (1151-1154), `iterate_ivrs_mappings` (1156-1172), `iterate_ivrs_entries` (1174-1198): `uint16_t seg` lookup on immutable `ivrs_maps` radix tree; `++seg` wraps cleanly to 0 to terminate iteration.
- Checked `amd_iommu_setup_device_table` (1232-1322): phantom-function loop (1301-1311) terminates when `PCI_SLOT(req_id) != pdev->sbdf.dev`, staying within `[0, ivrs_bdf_entries)`.
- Leads produced: `X44-0154-01` (O(`ivrs_bdf_entries`) scan per `IO_PAGE_FAULT` entry).

## (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in lines 1-1500:
  - `event_str[code - 1]` (548): `code` comes from hardware IOMMU event ring, and `event_str` only feeds internal `printk` format string (no data returned to guest).
  - `map[bdf]` (1190-1193), `ivrs_mappings[bdf]` (1221-1317), `dt[bdf]` (1259-1316), `ivrs_mappings[req_id]` (1307-1310): boot-only `__init` or dom0/serial keyhandler `'V'` paths.
- Leads produced: none.

## (c) Guest memory read twice (double fetch), unchecked guest handles, `copy_from_guest` / `copy_to_guest`
- Searched entire chunk for guest memory copies and handles: none present.
- Checked DMA-coherent IOMMU ring buffer reads in `iommu_read_log` (317, 335) and `parse_event_log_entry` (543): `entry[1]` is read in `iommu_read_log` (using `ACCESS_ONCE` in the erratum #732/#733 loop) and re-read in `parse_event_log_entry`, but `log->buffer` is IOMMU-hardware-written Xen memory, not guest-writable memory, and hardware does not reuse the slot until `head` is updated at line 348.
- Leads produced: none.

## (d) Locking (missing lock, wrong order, dropped lock with reused state, RCU, teardown races, UAF)
- Audited all locks used in lines 1-1500: `iommu->lock` (`spinlock_t`, non-recursive), `log->lock` (`spinlock_t`), `desc->lock` (`spinlock_t`), `pcidevs_lock()` (`rspinlock_t`).
- **Self-deadlock & lock-order inversion in `enable_iommu()` -> `set_x2apic_affinity()`**: `enable_iommu()` acquires `iommu->lock` at line 858, acquires `desc->lock` at line 880 (inverting the `desc->lock -> iommu->lock` order used by `iommu_msi_unmask` at 408, `iommu_msi_mask` at 419, and `set_x2apic_affinity` at 509), and then calls `set_x2apic_affinity(desc, NULL)` at line 884 when `iommu->msi.irq > 0 && iommu->ctrl.int_cap_xt_en` (always true on S3 resume on AMD x2APIC systems). `set_x2apic_affinity()` calls `spin_lock_irqsave(&iommu->lock, flags)` at line 509 on the same CPU, causing an immediate, deterministic self-deadlock.
- Checked `log->lock` in `iommu_read_log` (298) vs `pcidevs_lock()` in `parse_event_log_entry` -> `pci_check_disable_device` (578) and `parse_ppr_log_entry` (636): `log->lock` is acquired solely in softirq tasklet context at line 298 and never under `pcidevs_lock` or `iommu->lock`, so there is no ABBA or hardirq deadlock.
- Checked `iommu_reset_log` (393) modifying `log->head = 0` under `iommu->lock` without `log->lock`: serialized with `iommu_read_log` by the single global `amd_iommu_irq_tasklet` (`tasklet.c` `t->is_running`).
- Checked `parse_event_log_entry` (573-574): when `iommu_verbose` is enabled (false by default in Qubes), `amd_iommu_print_entries()` walks `dt[dev_id].pt_root` without holding `iommu->lock`, `pcidevs_lock`, or `d->arch.paging.lock` (noted under `X44-0154-01` as non-default caveat).
- Checked `iommu_msi_unmask` (411) / `iommu_msi_mask` (422): `host_masked` updated under caller's `desc->lock`.
- Checked `amd_iommu_init_cleanup` (1139): `xfree(iommu)` does not release `iommu->msi.irq` first, but this is `__init` boot-failure cleanup after `disable_iommu` masks interrupts.
- Leads produced: `X44-0154-02`.

## (e) Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grant maps; error-path leaks)
- No page, domain, RCU, or grant reference counts are acquired or released in lines 1-1500.
- Boot-only error-path resource hygiene checked: `set_iommu_interrupt_handler` (748-752) does not call `destroy_irq(irq)` if `!iommu->msi.dev`; `alloc_ivrs_mappings` (1227) does not check `radix_tree_insert()` return value; `amd_iommu_init_cleanup` (1139) does not release `iommu->msi.irq`. All are `__init` boot-failure paths unreachable by guests.
- Leads produced: none.

## (f) Error paths and state transitions leaving state half-updated
- Checked `set_iommu_command_buffer_control` (197-210), `set_iommu_event_log_control` (250-265), `set_iommu_ppr_log_control` (267-285), and their S3 resume caller `enable_iommu` (897-917): enabling writes `0` to hardware MMIO `HEAD` and `TAIL` registers without resetting software `iommu->cmd_buffer.tail`, `iommu->event_log.head`, and `iommu->ppr_log.head` to `0`. On S3 resume, `amd_iommu_flush_all_caches()` (917) immediately invokes `send_iommu_command()`, which hangs forever in `iommu_cmd.c:38-45` if pre-suspend `cmd_buffer.tail == cmd_buffer.size - 16`, or causes hardware to replay stale commands at `0..tail-16` otherwise; similarly, a non-zero pre-suspend `event_log.head` (trivially set by any driver-domain DMA fault prior to S3) causes `iommu_read_log()` to spin 1000 us per IRQ on zeroed entries and silently drop post-resume faults until hardware `TAIL` catches up.
- Checked `iommu_reset_log` (378-383): if `EventLogRun`/`PprLogRun` fails to clear in 1000 polls, returns early without clearing overflow or re-enabling `event_int_en`/`ppr_int_en` (requires broken hardware keeping Run=1 on overflow).
- Checked `amd_iommu_prepare` (1409-1452) partial state on `iov_supports_xt()` returning `-ENODEV` when `!has_xt`: intentionally leaves `ivrs_bdf_entries` and `ivrs_maps` populated with x2APIC bits cleared so `amd_iommu_init(false)` reuses them cleanly.
- Leads produced: `X44-0154-03`.

## (g) Hypercall continuations and preemption (guest-controlled counters, progress, unbounded work without preemption)
- No hypercall continuations in lines 1-1500.
- Checked `parse_event_log_entry` (558-583), `iommu_check_event_log` (586-628), `do_amd_iommu_irq` (688-709), and `amd_iommu_irq_tasklet` (711):
  - `amd_iommu_irq_tasklet` is a `DECLARE_SOFTIRQ_TASKLET` running in `__do_softirq()` (`xen/common/softirq.c:36-54`), which loops until all pending softirqs clear before returning to any vCPU.
  - Each pass drains up to 511 entries in `iommu_read_log()` under `spin_lock(&log->lock)` with no preemption, emitting un-ratelimited `printk(XENLOG_ERR)` (unlike VT-d's `XENLOG_G_WARNING`) and running up to `511 * ivrs_bdf_entries` `radix_tree_lookup` calls for `IO_PAGE_FAULT`.
  - `iommu_check_event_log()` re-schedules `amd_iommu_irq_tasklet` at lines 615 and 625 whenever `EVENT_LOG_INT` re-asserts, pinning the pCPU in `__do_softirq()`.
  - `pci_check_disable_device()` is skipped for non-`IO_PAGE_FAULT` events (e.g. `INVALID_DEV_REQUEST`, code 8) and can be bypassed for `IO_PAGE_FAULT` by a driver domain toggling `PCI_COMMAND_MASTER` through `xen-pciback` (`conf_space_header.c:84-90`).
- Leads produced: `X44-0154-01`.

## (h) `ASSERT()`-only checks (gone in release builds) and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Checked all `ASSERT()` sites (Qubes builds with `CONFIG_DEBUG` unset): lines 75, 100, 128, 156 assert non-NULL `dev_table`/`cmd_buffer`/`event_log`/`ppr_log` buffers in boot/S3 MMIO registration helpers; all four buffers are allocated and checked in `amd_iommu_init_one` (1075-1090) before `enable_iommu` runs.
- Checked all `BUG_ON()` sites:
  - Lines 296 (`iommu_read_log`) and 366 (`iommu_reset_log`): `BUG_ON(!iommu || ((log != &iommu->event_log) && (log != &iommu->ppr_log)))` — callers always pass valid `iommu` from `for_each_amd_iommu` and `&iommu->event_log` / `&iommu->ppr_log`; not guest-triggerable.
  - Lines 1205 (`alloc_ivrs_mappings`), 1238 (`amd_iommu_setup_device_table`), 1398 (`amd_iommu_prepare`): `__init` boot-only.
- No `domain_crash()` or `panic()` in lines 1-1500.
- Leads produced: none.

## (i) Uninitialised data copied to a guest (padding, partial structures)
- No structures or buffers are copied to guests in lines 1-1500.
- Leads produced: none.

## (j) 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- No 32-bit compat code (`CONFIG_PV32` is unset in Qubes).
- Checked PV/HVM/PVH interactions: `amd_iommu_init` (1474) calls `clear_iommu_hap_pt_share()`, so AMD HVM/PVH domains never share NPT with IOMMU page tables. Driver domains (`sys-net`/`sys-usb`, HVM with PV64 stubdom by default) reach the event log handler via passthrough DMA faults and `get_ivrs_mappings()` via MSI/MSI-X remapping; no PV/HVM/PVH mismatch bug inside lines 1-1500.
- Leads produced: none.

## (k) XSM checks for stub domains and driver domains
- No hypercall entry points or `xsm_*` checks in lines 1-1500 (`CONFIG_XSM` is unset in Qubes; dummy policy governs hypercalls elsewhere). Runtime functions in this chunk are reached via hardware IOMMU interrupts or internal calls from already-checked PCI/MSI paths.
- Leads produced: none.

## (l) Chunk's own XSA history (`XSA-36, XSA-373, XSA-378, XSA-442, XSA-524`)
- **XSA-36** (`2175710e8eee`, CVE-2013-0153, SP5100 erratum 28): `amd_sp5100_erratum28()` (1325-1352) and check at `amd_iommu_prepare()` (1400-1402) are complete in `r44` and `r43`.
- **XSA-373** (`df242851ddc9`, CVE-2021-28692, AMD IOMMU command buffer sizing): `allocate_cmd_buffer()` (1005-1033) correctly sizes the ring to `num_present_cpus() * 2 + 1` rounded to power-of-2 pages. However, the command-ring exhaustion hang class reappears on S3 resume because `set_iommu_command_buffer_control()` (197-210) resets MMIO HEAD/TAIL to 0 without resetting software `iommu->cmd_buffer.tail = 0`, causing `send_iommu_command()` to spin forever in `no cmd slot available` when pre-suspend `cmd_buffer.tail == cmd_buffer.size - 16` -> **`X44-0154-03`**.
- **XSA-378** (`92b8bc03bd` / `724eebcaeb66`, default-abort DTE prefill & intremap restriction): `amd_iommu_setup_device_table()` (1258-1262) prefills all DTEs with `.v = true, .iv = iommu_intremap` and `amd_iommu_prepare()` (1440-1441) sets `iommu_intremap_restricted` when `!has_xt`. Complete in `r44`.
- **XSA-442** (`5fc98b97084a`, CVE-2023-34326, flush IOMMU TLB with DTE): touches `_invalidate_all_devices()` (lines 1550+, outside this chunk) and `iommu_cmd.c`/`pci_amd_iommu.c`; `enable_iommu()` (916-917) invokes `amd_iommu_flush_all_caches()`. Complete in `r44`.
- **XSA-524** (`d7378932b1fc` + follow-up `ab77da87e9`, CVE-2024-21963 / AMD SN-3060, spare DTE entry for IOMMU off-by-one Device Table bound): **Not applied in `r44`** (`qubes-vmm-xen` `main` 4.22.0-1 lacks it in `dt_alloc_size` 949-953, `register_iommu_dev_table_in_mmio_space` 83-85, `amd_iommu_init_one` 1092-1094, and `amd_iommu_setup_device_table` 1258). `r43` already has the complete fix including `PFN_UP` (`0503-xsa524.patch`), upstream `xen` has both `d7378932b1fc` and `ab77da87e9`, and this exact `r44` gap was already identified and patched in `EXP-U16` (`/srv/qubes-lab/tracker/work/EXP-U16-ver/proof/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/patches/qubes-vmm-xen-main-apply-xsa524-525-535-543.patch`), so it is recorded here as a known duplicate rather than a new lead.
- Leads produced: `X44-0154-03` (related to XSA-373 command-buffer stall class).
