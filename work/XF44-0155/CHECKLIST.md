# Bug-Class Checklist — X44-0155

Chunk: `X44-0155` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | File: `xen/drivers/passthrough/amd/iommu_init.c:1501-1635` (8 functions, 135 lines).

All 8 functions in lines `1501-1635` were checked once per bug class:
`amd_iommu_init_late` (1502-1539), `invalidate_all_domain_pages` (1541-1548), `_invalidate_all_devices` (1550-1573), `invalidate_all_devices` (1575-1578), `amd_iommu_suspend` (1580-1585), `amd_iommu_crash_shutdown` (1587-1593), `amd_iommu_resume` (1595-1618), `amd_iommu_quiesce` (1620-1635).

## a. Sizes, counts and indices from a guest
- Checked: all loop bounds, integer types, shifts, and buffer offsets in `iommu_init.c:1501-1635` and their callees.
- Observations:
  - `_invalidate_all_devices` (`1557-1560`): `unsigned int bdf` iterates `0 .. ivrs_bdf_entries - 1`; `ivrs_mappings` is allocated with `ivrs_bdf_entries + 1` entries (`iommu_init.c:1056-1057`, `alloc_ivrs_mappings`), and `ivrs_bdf_entries <= 0x10000`, so `PCI_SBDF(seg, bdf)` and `ivrs_mappings[bdf]` stay in bounds.
  - `amd_iommu_init_late`, `invalidate_all_domain_pages`, `invalidate_all_devices`, `amd_iommu_suspend`, `amd_iommu_crash_shutdown`, `amd_iommu_resume`, `amd_iommu_quiesce` take `void` and accept no guest-supplied sizes, counts, or indices.
  - Ring-buffer index wrap interaction across S3 resume: `amd_iommu_resume` (`1607`) -> `enable_iommu` (`897`) -> `set_iommu_command_buffer_control` (`201-205`) zeroes hardware `CMD_BUFFER_HEAD` and `CMD_BUFFER_TAIL` without zeroing software `iommu->cmd_buffer.tail`. In `send_iommu_command` (`iommu_cmd.c:34-45`), if prior IOMMU activity left `iommu->cmd_buffer.tail == iommu->cmd_buffer.size - sizeof(cmd_entry_t)`, `tail` wraps to `0` and matches hardware `HEAD == 0` forever.
- Leads: `X44-0155-03`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked: all array and radix-tree indexing in `iommu_init.c:1501-1635`.
- Observations:
  - `irq_to_desc(iommu->msi.irq)` at `1522` (`amd_iommu_init_late`, `__init` boot-only, host-allocated IRQ).
  - `ivrs_mappings[bdf]` at `1560` (`_invalidate_all_devices`, loop counter `bdf`, dom0 S3 resume).
  - No guest-controlled array indices exist in this chunk.
- Leads: none.

## c. Guest memory access, double fetch, and guest handle checks
- Checked: all 8 functions in `iommu_init.c:1501-1635` and their direct callees for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or guest page mappings.
- Observations: none of the 8 functions read or write guest memory or operate on guest handles.
- Leads: none.

## d. Locking, lock ordering, RCU, teardown races, and use after free
- Checked: every lock acquisition/release and lockless traversal in `iommu_init.c:1501-1635` and their callees (`enable_iommu`, `disable_iommu`, `set_x2apic_affinity`, `send_iommu_command`, `iommu_read_log`, `amd_iommu_init_cleanup`, `enter_state`).
- Observations:
  - `amd_iommu_resume` (`1607`) -> `enable_iommu` (`858`) acquires non-recursive `spin_lock_irqsave(&iommu->lock, flags)`, then (`880`) acquires `spin_lock(&desc->lock)` (inverting the `desc->lock` -> `iommu->lock` order used by `iov_adjust_irq_affinities` at `812` and `amd_iommu_init_late` at `1524`), and when `iommu->msi.irq > 0 && iommu->ctrl.int_cap_xt_en` calls `set_x2apic_affinity(desc, NULL)` (`884`), which acquires `spin_lock_irqsave(&iommu->lock, flags)` again at `509`, causing a recursive self-deadlock on `iommu->lock`.
  - `amd_iommu_init_late` (`1524-1532`): uses `spin_lock(&desc->lock)` (not `spin_lock_irqsave`) and calls `set_iommu_event_log_control` / `set_iommu_ppr_log_control` without `iommu->lock`; runs on BSP before `smp_prepare_cpus()` and `spin_debug_enable()` (`xen/arch/x86/setup.c:2110-2114`) while IOMMU vectors are not yet programmed.
  - `invalidate_all_domain_pages` (`1545`): traverses `for_each_domain(d)` without `rcu_read_lock(&domlist_read_lock)`; `enter_state()` (`xen/arch/x86/acpi/power.c:191-213`) freezes all domains, disables the scheduler, offlines all non-boot CPUs, and disables local IRQs before calling `device_power_up()`.
  - `amd_iommu_crash_shutdown` (`1592`): calls `disable_iommu(iommu)` which acquires `spin_lock_irqsave(&iommu->lock, flags)`; in the crash-kexec path (`nmi_shootdown_cpus` at `xen/arch/x86/crash.c:170`), another CPU shot down by NMI could have held `iommu->lock` (gated off in Qubes by `# CONFIG_KEXEC is not set` and `iommu_crash_disable == false`).
  - `amd_iommu_quiesce` (`1620-1635`): updates `iommu->ctrl.int_cap_xt_en` and writes MMIO without `iommu->lock`, matching its reboot/crash context (`smp_send_stop` / `nmi_shootdown_cpus`) where other CPUs are stopped.
- Leads: `X44-0155-02`.

## e. Reference counts
- Checked: all 8 functions in `iommu_init.c:1501-1635` for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant reference counts.
- Observations: no reference counts are acquired or released in this chunk.
- Leads: none.

## f. Error paths and state transitions leaving state half-updated
- Checked: error branches, suspend/resume state transitions, and cleanup paths across `iommu_init.c:1501-1635`.
- Observations:
  - `amd_iommu_suspend` (`1580-1585`): unconditionally invokes `amd_iommu_crash_shutdown()` -> `disable_iommu(iommu)` (`941`), clearing `IommuEn = 0` (`iommu->ctrl.iommu_en = 0`) on every AMD IOMMU even when `force_iommu` is set (`iommu=required` or `iommu_x2apic_enabled` at `xen/arch/x86/apic.c:845`), unlike `vtd_suspend()` (`xen/drivers/passthrough/vtd/iommu.c:2978-2980`). This disables DMA translation and interrupt remapping before `lapic_suspend()`, `ACPI_FLUSH_CPU_CACHE()` (`wbinvd`), `do_suspend_lowlevel()`, and `acpi_enter_sleep_state()`, and also across the rollback path if `lapic_suspend()` fails (`power.c:106-107, 215-219`).
  - `amd_iommu_resume` (`1606`): calls `disable_iommu(iommu)` to ensure hardware was not touched before re-enablement, but `amd_iommu_suspend()` already cleared `iommu->enabled = 0`, causing `disable_iommu()` to return immediately at `926` (`if ( unlikely(!iommu->enabled) ) goto out;`) without disabling any IOMMU registers firmware may have left enabled.
  - `amd_iommu_resume` (`1607`) -> `enable_iommu` (`897-905`): `set_iommu_command_buffer_control` (`201-205`), `set_iommu_event_log_control` (`254-258`), and `set_iommu_ppr_log_control` (`271-275`) zero hardware HEAD/TAIL MMIO registers without resetting software `iommu->cmd_buffer.tail`, `iommu->event_log.head`, or `iommu->ppr_log.head` (compare `iommu_reset_log` at `393` which sets `log->head = 0`).
  - `amd_iommu_init_late` (`1509-1536`, `__init` boot-only): if `iterate_ivrs_mappings(amd_iommu_setup_device_table)` returns an error at `1510`, execution still enters `for_each_amd_iommu` (`1512`), calls `set_iommu_interrupt_handler()`, and enables event/PPR logs before calling `amd_iommu_init_cleanup()` at `1536`; `amd_iommu_init_cleanup()` (`1121-1140`) frees `struct amd_iommu` without releasing/destroying IRQs registered by `set_iommu_interrupt_handler()`.
  - `_invalidate_all_devices` (`1559-1568`, dom0 S3 resume fallback on `!ia_sup` hardware): calls `find_iommu_for_device(PCI_SBDF(seg, bdf))` for every `bdf < ivrs_bdf_entries` instead of reading `ivrs_mappings[bdf].iommu`. With `init_done == 1`, `find_iommu_for_device()` (`pci_amd_iommu.c:42-60`) shallow-copies `ivrs_mappings[bd0]` (including `intremap_table` and `intremap_inuse` pointers) into missing non-zero functions `bd0+1..bd0+7` while rewriting `dte_requestor_id = sbdf.bdf` and logging warnings.
- Leads: `X44-0155-01`, `X44-0155-02`, `X44-0155-03`.

## g. Hypercall continuations and preemption
- Checked: all 8 functions in `iommu_init.c:1501-1635` and their callers for hypercall continuation state and unbounded loops.
- Observations:
  - None of the 8 functions create or resume hypercall continuations. `enter_state()` runs on CPU 0 via `continue_hypercall_on_cpu(0, enter_state_helper, ...)` (`power.c:383`) with IRQs off and only dom0 allowed (`xsm_platform_op(XSM_PRIV)`).
  - Unbounded spin loops reachable from `amd_iommu_resume` (`1607`) occur via `send_iommu_command()` (`iommu_cmd.c:38-45`) when `cmd_buffer.tail` is desynchronized (`tail == size - 16` before suspend) and via `spin_lock_irqsave(&iommu->lock)` recursive deadlock in `set_x2apic_affinity()` (`509`).
- Leads: `X44-0155-02`, `X44-0155-03`.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked: all assertions and crash macros in `iommu_init.c:1501-1635`.
- Observations:
  - Only one assertion appears in `1501-1635`: `ASSERT(iommu->ctrl.int_cap_xt_en);` at `1525` in `__init amd_iommu_init_late()`. That function is called only from `iov_detect()` (`pci_amd_iommu.c:317`) when `init_done != 0`, which holds only after `iov_enable_xt()` -> `amd_iommu_init(true)` succeeded with `has_xt == true` and set `iommu->ctrl.int_cap_xt_en = true` for all IOMMUs (`1437`).
  - No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` exists in `1501-1635`.
  - Note: unlike `vtd_resume()` (`vtd/iommu.c:3039-3040`), `amd_iommu_resume()` calls `void enable_iommu()` and does not verify hardware re-enablement or panic when `force_iommu` is set.
- Leads: none.

## i. Uninitialised data copied to a guest
- Checked: all 8 functions in `iommu_init.c:1501-1635`.
- Observations: none copy structures or buffers to guest memory.
- Leads: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPU state
- Checked: all 8 functions in `iommu_init.c:1501-1635` and S3/S5 interaction with Qubes domain types (`qubes-core-admin`, `xen-pciback`, `power.c`).
- Observations:
  - No 32-bit compat translation exists in this chunk.
  - Under Qubes OS, driver domains (`sys-net`, `sys-usb`) are HVM with PV64 Linux stubdoms and PCI passthrough managed via dom0 `xen-pciback` (`drivers/xen/xen-pciback/pci_stub.c:1044-1052`, which defines neither `.driver.pm` nor `.shutdown`).
  - `enter_state()` freezes all domain vCPUs (`freeze_domains()`) and offlines APs (`disable_nonboot_cpus()`) before calling `amd_iommu_suspend()`, but freezing vCPUs does not halt active PCIe hardware DMA engines.
- Leads: `X44-0155-01`.

## k. XSM checks
- Checked: every entry path from hypercalls to all 8 functions in `iommu_init.c:1501-1635`.
- Observations:
  - `amd_iommu_init_late`: `__init`, no hypercall path.
  - `amd_iommu_suspend`, `amd_iommu_resume`, `invalidate_all_domain_pages`, `_invalidate_all_devices`, `invalidate_all_devices`: entered via `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:502`), gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at line `254` (dom0 only under Qubes dummy XSM policy).
  - `amd_iommu_crash_shutdown` (crash path) and `amd_iommu_quiesce`: reached via `machine_restart()` (dom0 shutdown/reboot or hypervisor panic) or `kexec_crash()` / `machine_kexec()` (`CONFIG_KEXEC` unset in Qubes `xen/.config`).
  - No missing XSM check exposes direct invocation of these 8 functions to a stub domain, driver domain, or qube.
- Leads: none.

## l. Chunk XSA history and completeness of past fixes
- Checked: all 5 historical XSAs listed in `xsa-history.tsv` for `xen/drivers/passthrough/amd/iommu_init.c` (`XSA-36`, `XSA-373`, `XSA-378`, `XSA-442`, `XSA-524`) in `/srv/qubes-lab/repos/xen`.
- Observations:
  - `XSA-36` (`2175710e8eee`, SP5100 SATA combined mode) and `XSA-524` (`d7378932b1fc`, spare device table entry) and `XSA-378` (`724eebcaeb66`) touched code outside `1501-1635`.
  - `XSA-373` (`df242851ddc9`, CVE-2021-28692) sized the AMD IOMMU command buffer dynamically to prevent `send_iommu_command()` (`while (tail == HEAD) cpu_relax()`) hangs. In this chunk, `amd_iommu_resume` (`1607`) -> `enable_iommu` -> `set_iommu_command_buffer_control` zeroes hardware `HEAD`/`TAIL` without zeroing software `iommu->cmd_buffer.tail`, re-introducing the same `while (tail == HEAD) cpu_relax()` command-buffer hang on S3 resume whenever `cmd_buffer.tail == cmd_buffer.size - sizeof(cmd_entry_t)` (`X44-0155-03`).
  - `XSA-442` (`5fc98b97084a`, CVE-2023-34326) modified `_invalidate_all_devices()` at `1563-1567` to pass `DOMID_INVALID` to `amd_iommu_flush_device()`, relying on `invalidate_all_domain_pages()` (`1541-1548`) to flush all domain IOMMU TLBs. Checking that fix site reveals two gaps on legacy `!ia_sup` IOMMUs:
    1. `invalidate_all_domain_pages()` iterates `for_each_domain(d)` (`domain_list`), which omits `dom_io` and quarantined PCI devices' per-device `pdev->arch.pseudo_domid` values (`0x8000..0xffff`).
    2. `_invalidate_all_devices()` (`1560, 1567`) flushes `req_id = ivrs_mappings[bdf].dte_requestor_id` and does not also flush `bdf` when a device has both valid select (`ivrs_mappings[bdf].valid`) and alias (`ivrs_mappings[req_id].valid`, `req_id != bdf`) IVRS entries, even though `get_dma_requestor_id()` (`pci_amd_iommu.c:80-82`) uses `bdf` for DMA DTE setup.
- Leads: `X44-0155-03`.
