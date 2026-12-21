# Bug-Class Checklist — Chunk X43-0051

Chunk: `X43-0051` (`r43`, `xen/drivers/passthrough/amd/iommu_init.c:1476-1657`, 9 functions: `amd_iommu_init`, `amd_iommu_init_late`, `invalidate_all_domain_pages`, `_invalidate_all_devices`, `invalidate_all_devices`, `amd_iommu_suspend`, `amd_iommu_crash_shutdown`, `amd_iommu_resume`, `amd_iommu_quiesce`).

## (a) Sizes, counts, and indices from a guest
- Checked all loops and array/table indices across lines `1476-1657`:
  - `amd_iommu_init` (`1501`), `amd_iommu_init_late` (`1534`), `amd_iommu_crash_shutdown` (`1613`), `amd_iommu_resume` (`1622`), `amd_iommu_quiesce` (`1646`): iterate internal `amd_iommu_head` linked list built from ACPI IVRS at boot.
  - `invalidate_all_domain_pages` (`1567`): iterates Xen's `domain_list`.
  - `_invalidate_all_devices` (`1579-1592`): `unsigned int bdf` loops `0 <= bdf < ivrs_bdf_entries`, indexing `ivrs_mappings[bdf]` which `alloc_ivrs_mappings()` (`1239`) allocates with `ivrs_bdf_entries + 1` elements (`ivrs_bdf_entries` comes from ACPI IVRS at boot, never from a guest). `req_id` is `u16` loaded from `ivrs_mappings[bdf].dte_requestor_id`.
  - `amd_iommu_resume` (`1629`) -> `enable_iommu` (`914, 918, 921`) -> `set_iommu_{command_buffer,event_log,ppr_log}_control` (`216-217, 269-270, 286-287`): zeroes hardware ring HEAD/TAIL registers while leaving software ring offsets (`iommu->cmd_buffer.tail`, `iommu->event_log.head`, `iommu->ppr_log.head`) unchanged; if `cmd_buffer.tail == cmd_buffer.size - sizeof(cmd_entry_t)`, `send_iommu_command()` (`iommu_cmd.c:34-45`) wraps `tail` to `0 == HEAD` and loops forever.
- Leads produced: `X43-0051-03`.

## (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in lines `1476-1657`:
  - Only direct array indexing in the chunk is `ivrs_mappings[bdf]` in `_invalidate_all_devices` (`1582`), where `bdf` is a sequential loop counter `0 .. ivrs_bdf_entries - 1`, not guest-controlled.
  - No guest-controlled index enters any function in this chunk.
- Leads produced: none.

## (c) Guest memory read twice (double fetch) / `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Checked lines `1476-1657` for any guest-memory access or guest handle helper:
  - None of the 9 functions take a guest handle or access guest memory.
  - Entry into the S3/S5 functions goes through `do_platform_op` (`xen/arch/x86/platform_hypercall.c:223`), which copies `struct xen_platform_op` once into a stack local `curop` before `xsm_platform_op(XSM_PRIV, op->cmd)` (`229`).
- Leads produced: none.

## (d) Locking, lock order, RCU, teardown races, and use-after-free
- Checked every lock acquisition, RCU traversal, and callee lock chain across lines `1476-1657`:
  - `amd_iommu_init_late` (`1546-1549`): acquires `spin_lock(&desc->lock)` (without `_irqsave`, acceptable at boot before `set_iommu_event_log_control(..., ENABLED)` at `1551` and `set_x2apic_affinity` at `1548`), then `set_x2apic_affinity()` acquires `spin_lock_irqsave(&iommu->lock, flags)` (`523`), establishing lock order `desc->lock -> iommu->lock` (matching `iommu_msi_mask`/`iommu_msi_unmask` at `422, 433`).
  - `amd_iommu_resume` (`1629`) -> `enable_iommu` (`873, 895, 899`) -> `set_x2apic_affinity` (`523`): `enable_iommu()` acquires non-recursive `spin_lock_irqsave(&iommu->lock, flags)` (`873`), then acquires `spin_lock(&desc->lock)` (`895`, inverting `desc->lock -> iommu->lock`), then calls `set_x2apic_affinity(desc, NULL)` (`899`), which acquires `spin_lock_irqsave(&iommu->lock, flags)` (`523`) a second time on the same CPU, causing an unconditional self-deadlock on S3 resume when `iommu->ctrl.int_cap_xt_en` is set (`spin_debug_disable()` at `power.c:233` only disables debug assertions, not ticket locking).
  - `invalidate_all_domain_pages` (`1567`): traverses `for_each_domain(d)` without `rcu_read_lock(&domlist_read_lock)`; safe at runtime because `enter_state()` (`power.c:212-216, 232`) pauses all domains, offlines all non-boot CPUs, and disables IRQs before calling `device_power_up()`.
  - `_invalidate_all_devices` (`1581`): calls `find_iommu_for_device(seg, bdf)` across all `0 .. ivrs_bdf_entries - 1`; for any non-function-0 BDF missing from IVRS whose function 0 has an IOMMU, `find_iommu_for_device()` (`pci_amd_iommu.c:42-60`) shallow-copies `ivrs_mappings[bd0]` (including `intremap_table`, `intremap_inuse`, and `intremap_lock` by value) into `ivrs_mappings[bdf]` and sets `dte_requestor_id = bdf`. That leaves two `ivrs_mappings` entries pointing to the same `intremap_table`/`intremap_inuse` under separate spinlocks and eligible for double-free if `amd_iommu_remove_device()` is ever called for both (firmware-IVRS- and dom0-dependent; no guest trigger).
  - `amd_iommu_crash_shutdown` (`1614`) -> `disable_iommu()` (`941`): takes `spin_lock_irqsave(&iommu->lock, flags)`; in a kexec crash after NMI CPU shootdown (`crash.c:165`), this would deadlock if a shot-down CPU held `iommu->lock`, though `CONFIG_KEXEC` is unset and `iommu_crash_disable` is `false` under Qubes defaults.
  - `amd_iommu_quiesce` (`1642-1657`): intentionally lockless on `iommu->lock` because it runs from `smp_send_stop()` / `crash.c`.
- Leads produced: `X43-0051-02`.

## (e) Reference counts and leaks/underflows on error paths
- Checked all functions in lines `1476-1657` for page/domain/grant/RCU reference counting:
  - None of the 9 functions call `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant map helpers.
  - `amd_iommu_init` (`1519-1520`) and `amd_iommu_init_late` (`1557-1558`) release boot allocations via `amd_iommu_init_cleanup()` (`1136-1178`) on error.
- Leads produced: none.

## (f) Error paths leaving state half-updated
- Checked every error branch and state transition in lines `1476-1657`:
  - `amd_iommu_init` (`1480-1521`): every failing step (`amd_iommu_prepare`, `iterate_ivrs_mappings`, `amd_iommu_init_one`) jumps to `error_out:` and calls `amd_iommu_init_cleanup()`.
  - `amd_iommu_init_late` (`1531-1558`): if `iterate_ivrs_mappings(amd_iommu_setup_device_table)` at `1532` fails (`rc < 0`), execution falls through into the `for_each_amd_iommu` loop (`1534-1555`) before checking `if ( rc ) amd_iommu_init_cleanup()` at `1557` (boot-only `__init` sloppiness; cleanup still runs and disables IOMMUs before returning `rc`).
  - `amd_iommu_suspend` (`1602-1607`): unconditionally calls `amd_iommu_crash_shutdown()` -> `disable_iommu()` (`IommuEn = 0`), leaving DMA translation and interrupt remapping disabled before `lapic_suspend()`, `wbinvd`, and ACPI S3/S5 entry (and during rollback if `lapic_suspend()` fails), ignoring `force_iommu`.
  - `amd_iommu_resume` (`1628-1639`):
    - Line `1628` calls `disable_iommu(iommu)`, which exits immediately (`943: if (unlikely(!iommu->enabled)) goto out;`) when `amd_iommu_suspend()` already cleared `iommu->enabled = 0`, failing its comment's goal of ensuring hardware was untouched by firmware before re-enablement.
    - Line `1629` calls `enable_iommu(iommu)`: in `r43`, stray `amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED)` (`911`, removed in `r44` by `83187a21fd`) executes with `pos = MSI_TYPE_IOMMU (2)` when `int_cap_xt_en` is set, corrupting PCI offset `4` (`PCI_COMMAND`); and `set_iommu_{command_buffer,event_log,ppr_log}_control()` zero hardware ring pointers while leaving software pointers stale.
    - On `!ia_sup` IOMMUs, `_invalidate_all_devices()` (`1582, 1589`) flushes `ivrs_mappings[bdf].dte_requestor_id` rather than `get_dma_requestor_id(seg, bdf)`, skipping `dt[bdf]` for devices with both valid select and valid alias IVRS entries; and `invalidate_all_domain_pages()` (`1567`) skips `dom_io` quarantine pseudo-domids (harmless under `CONFIG_IOMMU_QUARANTINE_BASIC=y` where `dom_io` tables contain no valid mappings).
  - `amd_iommu_quiesce` (`1648-1653`): clears `iommu->ctrl.int_cap_xt_en = false` while leaving `event_int_en`/`ppr_int_en` set in `iommu->ctrl`, only during host reboot/shutdown right before CPU halt.
- Leads produced: `X43-0051-01`, `X43-0051-02`, `X43-0051-03`.

## (g) Hypercall continuations and preemption
- Checked all loops and entry points:
  - `amd_iommu_init` and `amd_iommu_init_late` are `__init` boot functions.
  - S3/S5 suspend and resume run inside `enter_state()` via `continue_hypercall_on_cpu(0, enter_state_helper, &acpi_sinfo)` (`power.c:399`) with dom0-only privileges (`XSM_PRIV`), all domains frozen, and IRQs disabled; no guest-controlled continuation counter or loop bound exists.
  - Note: in `X43-0051-03`, `send_iommu_command()` (`iommu_cmd.c:38-45`) triggered by `amd_iommu_resume` (`1629` -> `934` or `1637`) enters a non-preemptible infinite `while` loop with IRQs disabled when `cmd_buffer.tail == cmd_buffer.size - 16`.
- Leads produced: `X43-0051-03`.

## (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked lines `1476-1657`:
  - Only `ASSERT()` in the chunk is `ASSERT(iommu->ctrl.int_cap_xt_en);` in `amd_iommu_init_late` (`1547`), which is `__init` boot-only (and compiled out in Qubes release builds where `CONFIG_DEBUG` is unset).
  - No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls exist directly in lines `1476-1657`.
- Leads produced: none.

## (i) Uninitialised data copied to a guest
- Checked all 9 functions: none copy any data back to a guest buffer or structure.
- Leads produced: none.

## (j) 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- Checked entry paths and domain-type assumptions:
  - No 32-bit compat layer (`CONFIG_PV32` is unset in Qubes `xen/.config`, and none of these functions handle hypercall ABI structs).
  - In `X43-0051-01` (`amd_iommu_suspend`), both HVM driver domains (`sys-net`/`sys-usb` with PCI passthrough) and any PVH/PV domain with PCI passthrough are affected because `freeze_domains()` only pauses vCPUs without stopping physical PCIe device DMA.
  - All other vCPUs and non-boot pCPUs are paused/offlined before `amd_iommu_suspend`/`amd_iommu_resume` execute.
- Leads produced: `X43-0051-01`.

## (k) XSM checks
- Checked every external entry point reaching lines `1476-1657`:
  - `amd_iommu_init` and `amd_iommu_init_late`: `__init`, no hypercall entry.
  - `amd_iommu_suspend`, `amd_iommu_resume`, `invalidate_all_domain_pages`, `_invalidate_all_devices`, `invalidate_all_devices`: reached exclusively via `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:460`), gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:229` (dummy XSM restricts to dom0).
  - `amd_iommu_crash_shutdown` (kexec path) and `amd_iommu_quiesce`: host reboot (`machine_restart`, dom0-only/panic) or kexec crash (`CONFIG_KEXEC` unset).
  - No stub domain or driver domain can invoke these paths directly; `X43-0051-01` and `X43-0051-03` operate across dom0-initiated S3/S5 transitions while driver domains exist.
- Leads produced: none (no missing `xsm_*` check).

## (l) Chunk's own XSA history (`XSA-36`, `XSA-373`, `XSA-378`, `XSA-442`, `XSA-524`)
- Checked each historical XSA recorded for `xen/drivers/passthrough/amd/iommu_init.c` in `xsa-history.tsv`:
  - `XSA-36` (`2175710e8eee`, SP5100 erratum 28 / per-device interrupt remapping): `amd_iommu_init` (`1480`) calls `amd_iommu_prepare()` which rejects SP5100 combined mode when `amd_iommu_perdev_intremap` is set (`1422-1424`), and `amd_iommu_setup_device_table()` (`1487`, `1532`) sets up per-device interrupt remap tables. However, `amd_iommu_suspend` (`1604`) clears `IommuEn = 0` before S3/S5 entry, disabling both DMA remapping and interrupt remapping (`X43-0051-01`).
  - `XSA-373` (`df242851ddc9`, command buffer sizing / stall): checked command-buffer ring handling across S3 resume (`amd_iommu_resume:1629` -> `enable_iommu:914` -> `set_iommu_command_buffer_control:216-217`); hardware HEAD/TAIL are zeroed without resetting `iommu->cmd_buffer.tail`, re-introducing a permanent command-buffer stall on resume when `cmd_buffer.tail == cmd_buffer.size - 16` (`X43-0051-03`).
  - `XSA-378` (`724eebcaeb66`, IOMMU device-table/quarantine setup): checked `amd_iommu_init` (`1487, 1496`), `amd_iommu_init_late` (`1532`), `invalidate_all_domain_pages` (`1567-1569`), and `_invalidate_all_devices` (`1579-1592`). `clear_iommu_hap_pt_share()` runs unconditionally (`1496`); `invalidate_all_domain_pages` omits `dom_io` quarantine pseudo-domids, which has no stale-mapping impact under `CONFIG_IOMMU_QUARANTINE_BASIC=y` because `dom_io` tables contain no valid mappings.
  - `XSA-442` (`5fc98b97084a`, flush IOMMU TLB when flushing DTE): checked `_invalidate_all_devices` (`1589`), which intentionally passes `DOMID_INVALID` to `amd_iommu_flush_device()` because `amd_iommu_resume` (`1637-1638`) follows `invalidate_all_devices()` with `invalidate_all_domain_pages()`.
  - `XSA-524` (`d7378932b1fc`, Qubes patch `0503`, CVE-2024-21963 / AMD SN-3060, spare DTE allocation): checked Qubes `r43` patch `0503` and follow-up upstream commit `ab77da87e9` ("AMD/IOMMU: correct devtab size writing"). Confirmed `r43` already includes the `PFN_UP` page-count fix in `register_iommu_dev_table_in_mmio_space()` (`95`), pre-fills extra DTEs with `.v = true, .rsvd = 3` (`1297-1301`), sets `iommu->dev_table.entries = ivrs_bdf_entries` in `amd_iommu_init_one()` (`1123`, called from `amd_iommu_init:1508`), and bounds `_invalidate_all_devices()` by `ivrs_bdf_entries` (`1579`). No XSA-524 regression remains in chunk `X43-0051`.
- Leads produced: `X43-0051-01`, `X43-0051-03`.
