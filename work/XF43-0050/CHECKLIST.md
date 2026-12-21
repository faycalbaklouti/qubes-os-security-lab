# Bug-Class Checklist — Chunk X43-0050 (`xen/drivers/passthrough/amd/iommu_init.c:1-1475`, tree `r43`)

Each class below records what was checked across lines 1-1475 (all 55 functions) of `xen/drivers/passthrough/amd/iommu_init.c` in tree `r43`, and the lead IDs it produced.

## (a) Sizes, counts, and indices from a guest
- Checked `parse_event_log_entry` (`540-598`):
  - `code` extracted from `entry[1]` (`IOMMU_EVENT_CODE_MASK`, 4-bit field `0..15`) at `557-558`. `code == 0` cannot reach `parse_event_log_entry` because `iommu_read_log` (`330-349`) spins until `code != 0` or aborts to `goto out`. `code <= ARRAY_SIZE(event_str)` (`8`) at `561` guards `event_str[code - 1]` (`562`), so `event_str` indexing is in-bounds `[0..7]`.
  - `device_id` (`entry[0] & 0xffff`) at `567` is passed to `amd_iommu_print_entries(iommu, device_id, daddr_to_dfn(addr))` at `588` when `iommu_verbose` is set (`false` by default). `amd_iommu_print_entries` (`iommu_map.c:566-608`) directly indexes `dt[dev_id]` without checking `dev_id < iommu->dev_table.entries`, so an out-of-range hardware/device-reported `device_id` (exceeding `ivrs_bdf_entries`, e.g. on an `IO_PAGE_FAULT` or if `dev_table` is smaller than 2 MiB) could read past the Device Table buffer under non-default `iommu=verbose` (though AMD-Vi hardware generates `ILLEGAL_DEV_TABLE_ENTRY` rather than `IO_PAGE_FAULT` for `DeviceID > DevTabSize`, so `device_id` on an `IO_PAGE_FAULT` stays within the programmed 4 KB-aligned `DevTabSize`).
  - `for ( bdf = 0; bdf < ivrs_bdf_entries; bdf++ )` at `590` strictly bounds `bdf` before `get_dma_requestor_id(iommu->seg, bdf)` (`pci_amd_iommu.c:79` `BUG_ON(bdf >= ivrs_bdf_entries)`).
- Checked `iommu_read_log` (`301-368`): `tail` is masked with `IOMMU_RING_BUFFER_PTR_MASK` (`0x7fff0`, 16-byte aligned) at `322`. `log->head` advances by `entry_size` (`16`) and wraps to `0` on `log->head == log->size` (`356-358`). Hardware limits `tail < log->size` because `register_iommu_{event,ppr}_log_in_mmio_space` programs `power_of2_entries` matching `log->size` (`151-159, 179-187`).
- Checked `parse_ppr_log_entry` (`644-656`): `device_id` is masked to 16 bits and passed to `pci_get_real_pdev(PCI_SBDF(iommu->seg, device_id))`, which traverses linked lists safely without array indexing.
- Checked `get_ivrs_mappings` (`1180-1183`): `seg` is `uint16_t`, passed to `radix_tree_lookup(&ivrs_maps, seg)` which handles any key cleanly.
- Checked `iterate_ivrs_mappings` (`1185-1201`) and `iterate_ivrs_entries` (`1203-1227`): `uint16_t seg` terminates on wraparound `++seg == 0` at `1198` and `1224`; `bdf` is bounded by `ivrs_bdf_entries` at `1217`.
- Checked boot sizing functions (`dt_alloc_size` `966-983`, `register_iommu_dev_table_in_mmio_space` `82-104`, `allocate_cmd_buffer` `1035-1063`, `alloc_ivrs_mappings` `1229-1259`, `amd_iommu_setup_device_table` `1261-1361`):
  - `dt_alloc_size` (`966-983`, patch 503): `nr = ROUNDUP(ivrs_bdf_entries, 128)`; if `nr < 65536`, `++nr`, forcing allocation of at least one spare 4 KB page beyond `PFN_UP(ivrs_bdf_entries * 32)` (for `ivrs_bdf_entries <= 65536`, `nr * 32 <= 2 MiB`, no 32-bit overflow).
  - `register_iommu_dev_table_in_mmio_space` (`95-98`, patch 503): `PFN_UP(iommu->dev_table.entries * 32) - 1` fits in the 9-bit `IOMMU_DEV_TABLE_SIZE_MASK` (`0..511`, representing `4 KB .. 2 MB`) for `1 <= ivrs_bdf_entries <= 65536`.
  - `allocate_cmd_buffer` (`1051-1054`): `BUILD_BUG_ON(CONFIG_NR_CPUS * 2 >= IOMMU_CMD_BUFFER_MAX_ENTRIES)` prevents ring size overflow.
- Leads produced: `X43-0050-01` (secondary `iommu_verbose` note in `parse_event_log_entry`).

## (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing site in `iommu_init.c:1-1475`:
  - `event_str[code - 1]` (`562`): `code` is a 4-bit hardware IOMMU event code (`1..15`) read from the IOMMU event log in hypervisor RAM, not a guest-supplied syscall/hypercall index; guarded by `code <= ARRAY_SIZE(event_str)` (`561`).
  - `dt[bdf]` (`1288, 1298, 1312, 1355`) and `ivrs_mappings[bdf]` / `ivrs_mappings[req_id]` (`1250, 1253, 1307-1356`): `__init` boot-only code indexed by loop variable `bdf < ivrs_bdf_entries`.
  - `map[bdf]` (`1219-1222` in `iterate_ivrs_entries`): boot cleanup and dom0 debug keyhandler `V` only, loop variable `bdf < ivrs_bdf_entries`.
  - `entry[0..3]` (`330, 348, 354, 557, 567-570, 597, 647`): constant indices into 16-byte hardware log entries.
- Leads produced: none.

## (c) Guest memory read twice (double fetch) or unchecked guest handles
- Checked the entire chunk (`1-1475`): there are no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls in `iommu_init.c`.
- Checked hardware DMA ring reads in `iommu_read_log` (`326-354`): `entry[1]` is read to check `code != 0` (`330, 348` via `ACCESS_ONCE`), then passed to `parse_event_log_entry` (`557`) which re-reads `entry[1]` and `entry[0,2,3]` from the IOMMU-owned event log ring in Xen memory before clearing `ACCESS_ONCE(entry[1]) = 0` (`354`). Because the IOMMU writes a log entry once before advancing `TAIL` and never modifies an entry after `code != 0` until Xen advances `HEAD` (`361`), there is no guest-controllable double-fetch race.
- Leads produced: none.

## (d) Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked every spinlock acquisition and release in lines `1-1475`:
  - `iommu->lock` (`spinlock_t`, non-recursive): acquired in `iommu_msi_unmask` (`422`), `iommu_msi_mask` (`433`), `set_x2apic_affinity` (`523`), `iommu_check_event_log` (`612`), `iommu_check_ppr_log` (`670`), `iommu_interrupt_handler` (`732`), `enable_iommu` (`873`), `disable_iommu` (`941`).
  - `desc->lock`: acquired before `iommu->lock` in `do_IRQ` (`xen/arch/x86/irq.c:2022`) -> `iommu_msi_{ack,end,unmask,mask}` (`422, 433`), `iov_adjust_irq_affinities` (`827`) -> `set_x2apic_affinity` (`523`), and `amd_iommu_init_late` (`1546`) -> `set_x2apic_affinity` (`523`).
  - **Self-deadlock & lock-order inversion in `enable_iommu` (`873, 895, 899`) -> `set_x2apic_affinity` (`523`)**: `enable_iommu()` holds non-recursive `iommu->lock` (`873`), acquires `desc->lock` (`895`, inverting `desc->lock -> iommu->lock`), and when `iommu->ctrl.int_cap_xt_en` is true (`897`) calls `set_x2apic_affinity(desc, NULL)` (`899`), which unconditionally re-acquires `iommu->lock` (`523`) whenever `dest != BAD_APICID`, hanging CPU 0 on every AMD x2APIC S3 resume. -> **LEAD X43-0050-02**.
  - `log->lock` vs `iommu->lock`: `iommu_read_log` (`311, 365`) takes `log->lock` without `iommu->lock`; `iommu_reset_log` (`406`) writes `log->head = 0` under `iommu->lock` without `log->lock`, which is serialized only because both run exclusively inside the single-instance `amd_iommu_irq_tasklet` (`do_amd_iommu_irq`). Note `enable_iommu()` on S3 resume runs single-CPU with APs offline and IRQs disabled, but fails to reset `cmd_buffer.tail`, `event_log.head`, and `ppr_log.head` -> **LEAD X43-0050-03**.
  - `parse_event_log_entry` (`587-593`): holds `log->lock` (from `iommu_read_log:311`) while calling `amd_iommu_print_entries()` (if `iommu_verbose=1`, without `pcidevs_lock`, `iommu->lock`, or domain paging lock — race with concurrent device teardown/page-table unmap) and `pci_check_disable_device()` (acquires `pcidevs_lock` inside `log->lock`; verified `log->lock` is never acquired under `pcidevs_lock`, so no ABBA deadlock, though `log->lock` is held across an unpreempted `O(ivrs_bdf_entries)` loop). -> **LEAD X43-0050-01**.
  - `amd_iommu_head` and `ivrs_maps`: mutated only during `__init` boot; read-only afterward (`get_ivrs_mappings`, `do_amd_iommu_irq`), so no runtime UAF or RCU race.
- Leads produced: `X43-0050-01`, `X43-0050-02`, `X43-0050-03`.

## (e) Reference counts (pages, domains, RCU domain locks, grant maps)
- Checked all 55 functions (`1-1475`): none call `get_page`, `put_page`, `get_domain`, `put_domain`, `rcu_lock_domain_by_id`, or grant-table functions.
- Checked IRQ/memory resource cleanup in `__init` error paths:
  - `set_iommu_interrupt_handler` (`748-816`): if `pci_get_pdev` returns `NULL` at `762`, returns `0` without calling `destroy_irq(irq)` (minor boot-failure leak only; `destroy_irq` is called at `808` on `request_irq`/`__setup_msi_irq` failure).
  - `amd_iommu_init_cleanup` (`1136-1178`): frees intremap tables, ring buffers, MMIO maps, `iommu` structs, and `ivrs_maps` (with device tables via `free_ivrs_mapping_callback`). Note `alloc_ivrs_mappings` (`1256`) ignores `radix_tree_insert` failure (boot-only).
- Leads produced: none.

## (f) Error paths leaving state half-updated
- Checked `iommu_reset_log` (`371-409`) and `iommu_check_event_log` (`615-631`) / `iommu_check_ppr_log` (`673-689`):
  - If `EVENT_LOG_OVERFLOW` is set (`616`), `iommu_check_event_log` calls `iommu_reset_log` (`617`) and skips the `else` branch (`618-631`) that re-enables `iommu->ctrl.event_int_en = true`. If `iommu_reset_log` times out waiting for `EVENT_LOG_RUN` to clear (`385-396`), it logs a warning and returns early without calling `set_iommu_event_log_control(iommu, ENABLED)` and without rescheduling `amd_iommu_irq_tasklet`; `event_int_en` remains `false` (disabled by `iommu_interrupt_handler:738`) unless `EVENT_LOG_INT` happens to remain set at `638`. In practice, hardware clears `EVENT_LOG_RUN` immediately upon setting `EVENT_LOG_OVERFLOW` (per AMD IOMMU specification §2.5.3), so `loop_count=1000` only expires on broken/hung hardware; noted as a minor error-path inconsistency rather than a guest-triggerable lead.
- Checked `enable_iommu` (`869-935`) on S3 resume:
  - Resets hardware MMIO `CMD_BUFFER_HEAD/TAIL`, `EVENT_LOG_HEAD/TAIL`, and `PPR_LOG_HEAD/TAIL` to `0` (`216-217, 269-270, 286-287`) while leaving software `cmd_buffer.tail`, `event_log.head`, and `ppr_log.head` at pre-suspend values -> **LEAD X43-0050-03**.
  - In `r43`, line `911` unconditionally executes `amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED)` even when `iommu->msi.irq == 0` (boot with `xt=true`, enabling MSI before any IRQ is configured) or when `iommu->ctrl.int_cap_xt_en == 1` (after `set_iommu_interrupt_handler` overwrote `iommu->msi.msi_attrib.pos = MSI_TYPE_IOMMU = 2`, so `__msi_set_enable` reads/writes `PCI_COMMAND` at offset `2 + 2 = 4`, setting `PCI_COMMAND_IO` instead of MSI enable). Fixed upstream in commit `83187a21fd` (`AMD/IOMMU: drop stray MSI enabling`), already in `r44`, missing in `r43`; boot/dom0 S3 only (noted in `CHECKLIST.md` and `SUMMARY.md`).
- Checked `map_iommu_mmio_region` (`45-55`): `r43` zeroes the entire 16 KB MMIO region with `memset(iommu->mmio_base, 0, IOMMU_MMIO_REGION_LENGTH)` at boot (removed upstream in `bdb30883f3` / `r44` for forthcoming platforms); boot-only, no guest reachability.
- Checked `amd_iommu_init_cleanup` (`1136-1178`) and `amd_iommu_prepare` (`1414-1475`): `__init` boot-only error paths properly disable IOMMUs, free rings/tables, and clear `iommu_enabled`.
- Leads produced: `X43-0050-03`.

## (g) Hypercall continuations, preemption, and unbounded work
- No hypercall continuation code exists in `iommu_init.c`.
- Checked runtime loops in softirq / IRQ / tasklet context:
  - `do_amd_iommu_irq` (`702-725`) is declared with `DECLARE_SOFTIRQ_TASKLET` (`725`), which executes inside `__do_softirq()` (`xen/common/softirq.c:36-54`) without a preemption/iteration bound.
  - `iommu_read_log` (`324-362`) drains up to `511` entries per call under `spin_lock(&log->lock)` (`311`), and for each `IOMMU_EVENT_IO_PAGE_FAULT` entry `parse_event_log_entry` (`572-593`) emits an un-ratelimited `printk(XENLOG_ERR ...)` (acquiring `console_lock` with IRQs off) and runs an unpreempted `for ( bdf = 0; bdf < ivrs_bdf_entries; bdf++ )` scan calling `get_dma_requestor_id()` -> `radix_tree_lookup()` on every iteration (up to `511 * 65536` ~ 33.5M lookups per drain).
  - `iommu_check_event_log` (`629, 639`) calls `tasklet_schedule(&amd_iommu_irq_tasklet)` while the tasklet is running (`t->is_running == 1`), causing `do_tasklet_work()` (`xen/common/tasklet.c:99-103`) to immediately re-enqueue and raise `TASKLET_SOFTIRQ` in the same `__do_softirq()` loop.
  - `pci_check_disable_device()` (`pci.c:1118-1144`) fails to stop sustained faults because (1) non-`IO_PAGE_FAULT` events (`INVALID_DEV_REQUEST`, code 8) never invoke it, and (2) `xen-pciback` `command_write()` (`conf_space_header.c:84-90`) lets a driver domain toggle `PCI_COMMAND_MASTER` back on even in non-permissive mode.
  - Inside `iommu_read_log` (`339-349`), the erratum #732/#733 wait loop spins for `IOMMU_LOG_ENTRY_TIMEOUT` (`1000` x `udelay(1)` = 1 ms) if `entry[1]` has `code == 0`, which is deterministically triggered on every post-S3 fault when `event_log.head != 0` due to `X43-0050-03`.
- Leads produced: `X43-0050-01`, `X43-0050-03`.

## (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every `ASSERT` and `BUG_ON` in lines `1-1475` (note `CONFIG_DEBUG` is off in Qubes `xen/.config`, so `ASSERT` compiles out):
  - `ASSERT(iommu->dev_table.buffer)` (`87`), `ASSERT(iommu->cmd_buffer.buffer)` (`113`), `ASSERT(iommu->event_log.buffer)` (`141`), `ASSERT(iommu->ppr_log.buffer)` (`169`): all guarded by boot allocation checks in `amd_iommu_init_one` (`1105-1124`) and `ppr_sup` (`888`).
  - `BUG_ON(!iommu || ((log != &iommu->event_log) && (log != &iommu->ppr_log)))` (`309, 379`): internal invariants always satisfied by callers (`609, 617, 667, 675`); unreachable by guest input.
  - `BUG_ON(!ivrs_bdf_entries)` (`1234`), `BUG_ON(ivrs_bdf_entries == 0)` (`1267`), `BUG_ON(!iommu_found())` (`1420`): `__init` boot-only invariants checked by callers (`1434-1439` and ACPI detection); unreachable by guests.
  - `BUILD_BUG_ON(...)` (`1051, 1059`): compile-time checks only.
  - No `domain_crash()` or `panic()` calls in this chunk.
- Leads produced: none.

## (i) Uninitialised data copied to a guest
- Checked all 55 functions (`1-1475`): no function copies data to guest memory or returns data to a guest hypercall buffer.
- Checked hardware DMA buffer initialization: `allocate_event_log` (`1070`) and `allocate_ppr_log` (`1078`) pass `clear = true` (zeroing full `PAGE_SIZE << order` via `memset` at `1014`). `amd_iommu_setup_device_table` (`1275-1301`) initializes every DTE across the entire allocated buffer (`0 .. size/32 - 1`), including the spare entries added by patch 503 (`1297-1301`). `allocate_cmd_buffer` (`1062`) passes `clear = false`; during normal operation `send_iommu_command()` writes each 16-byte command before advancing `TAIL`, though on S3 resume `X43-0050-03` causes hardware to replay stale commands in `[0 .. cmd_buffer.tail)`.
- Leads produced: `X43-0050-03`.

## (j) 32-bit compat translation, PV/HVM/PVH differences, other vCPU state
- Checked all 55 functions (`1-1475`): no 32-bit compat layer (`CONFIG_PV32` is off in Qubes), no PV/HVM/PVH branching, and no vCPU state manipulation.
- Driver domains (`sys-net`, `sys-usb`) under Qubes OS defaults are HVM qubes with PV64 Linux stubdoms and dom0 `xen-pciback`, which affects how `PCI_COMMAND_MASTER` re-enabling works in `X43-0050-01`.
- Leads produced: none (context noted in `X43-0050-01`).

## (k) XSM checks for stub domains and driver domains
- Checked all 55 functions (`1-1475`): none are hypercall entry points or invoke `xsm_*`.
- Checked upstream callers of runtime-exposed functions:
  - `do_amd_iommu_irq` / `iommu_interrupt_handler`: hardware IRQ path (no hypercall/XSM gate; triggered by physical DMA from a passthrough device assigned to a driver domain).
  - `get_ivrs_mappings`: helper invoked by callers that enforce their own XSM checks (e.g., `PHYSDEVOP_*`, `XENMEM_reserved_device_memory_map`, `XEN_DOMCTL_assign_device`) or from internal IRQ/fault paths.
  - `enable_iommu` / `disable_iommu` / `iov_adjust_irq_affinities`: invoked only at boot or from `do_platform_op(XENPF_enter_acpi_sleep)` which requires `xsm_platform_op(XSM_PRIV)` (dom0-only under dummy XSM).
  - `iterate_ivrs_entries`: invoked only at boot cleanup or debug keyhandler `'V'` (dom0 console / `XEN_SYSCTL_debug_keys`, `XSM_PRIV`).
- Leads produced: none.

## (l) Chunk's own XSA history (`xsa-history.tsv`)
- Checked all 5 XSAs listed for `xen/drivers/passthrough/amd/iommu_init.c`:
  1. **XSA-36** (`2175710e8eee`, SP5100 SATA Combined mode erratum 28): `amd_sp5100_erratum28()` (`1364-1391`) is invoked in `amd_iommu_prepare()` (`1422-1424`) whenever `iommu_intremap && amd_iommu_perdev_intremap` (`true` by default) and scans all 256 buses for PCI `1002:4385` at `D0x14F0` reg `0xad` bit 3. Fix is intact in `r43`.
  2. **XSA-373** (`df242851ddc9`, command buffer sizing to prevent guest-triggered command ring exhaustion): `allocate_cmd_buffer()` (`1035-1063`) sizes the command buffer to at least `num_present_cpus() * 2 + 1` rounded up to a power-of-2 page multiple (`BUILD_BUG_ON` at `1051`). Fix holds at runtime, **but** on ACPI S3 resume `set_iommu_command_buffer_control()` (`210-223`) zeroes hardware `HEAD`/`TAIL` without resetting `iommu->cmd_buffer.tail = 0`, re-introducing the exact `send_iommu_command()` infinite `"no cmd slot available"` spin-loop whenever `cmd_buffer.tail == cmd_buffer.size - 16` -> **LEAD X43-0050-03**.
  3. **XSA-378** (`724eebcaeb66`, AMD IOMMU DTE / intremap table initialization & quarantine): verified `amd_iommu_setup_device_table()` (`1287-1291`) prefills all active DTEs with `.v = true, .iv = iommu_intremap` and zeroed `ioctl`/`int_ctl`/`sys_mgt` (aborting all unconfigured requests) before enabling the IOMMU. Fix is intact in `r43`.
  4. **XSA-442** (`5fc98b97084a`, flush IOMMU TLB when flushing DTE): verified `r43` calls `amd_iommu_flush_device()` with `DOMID_INVALID` in `_invalidate_all_devices()` and `amd_iommu_flush_all_caches()` in `enable_iommu()` (`934`). Fix is intact in `r43`.
  5. **XSA-524** (`CVE-2024-21963`, `d7378932b1fc` + follow-up `ab77da87e9`, Qubes `release4.3` patch `503`): verified all 4 patched sites in `r43`:
     - `register_iommu_dev_table_in_mmio_space()` (`95-96`) already includes the `ab77da87e9` `PFN_UP(iommu->dev_table.entries * IOMMU_DEV_TABLE_ENTRY_SIZE) - 1` fix (does **not** have the buggy `ROUNDUP(...) - 1` byte-vs-page regression from the initial `d7378932b1fc` commit);
     - `dt_alloc_size()` (`966-983`) rounds `ivrs_bdf_entries` up to a page multiple of DTEs and adds `+1` entry whenever `nr < 65536`, guaranteeing at least one spare allocated page (and spare entries) past the programmed hardware `DevTabSize`;
     - `amd_iommu_init_one()` (`1123`) sets `iommu->dev_table.entries = ivrs_bdf_entries` so trailing scratch entries are not reported to hardware in `DevTabSize`;
     - `amd_iommu_setup_device_table()` (`1287-1301`) prefills `[0 .. ivrs_bdf_entries - 1]` with abort DTEs and `[ivrs_bdf_entries .. size/32 - 1]` with `{ .v = true, .rsvd = 3 }` per AMD SN-3060 recommendation.
     - Note: because `ivrs_bdf_entries` can be non-page-aligned (e.g., `24`), `PFN_UP(24 * 32) = 1` page = `128` entries (`0..127`), so entries `24..127` inside the programmed first page also carry `{ .v = true, .rsvd = 3 }` (raising `ILLEGAL_DEV_TABLE_ENTRY` if touched by a non-IVRS BDF), while the extra allocated page `128..255` catches the AMD SN-3060 off-by-one hardware read past `DevTabSize`. Fix is complete in `r43` (whereas `r44` 4.22.0-1 lacks patch 503, already tracked separately in `EXP-U16`).
- Leads produced: `X43-0050-03`.
