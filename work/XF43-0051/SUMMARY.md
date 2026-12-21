# Summary — Chunk X43-0051 (`XF43-0051`)

- **Chunk:** `X43-0051` | tree `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9) | class `G` | `xen/drivers/passthrough/amd/iommu_init.c:1476-1657` (182 lines, 9 functions)
- **Ledger counts (9 functions total):**
  - `clean`: 4 (`invalidate_all_domain_pages`, `_invalidate_all_devices`, `invalidate_all_devices`, `amd_iommu_crash_shutdown`)
  - `lead`: 2 (`amd_iommu_suspend`, `amd_iommu_resume` — 3 distinct defects logged in `FINDINGS.md`)
  - `unreachable`: 3 (`amd_iommu_init`, `amd_iommu_init_late`, `amd_iommu_quiesce`)
  - `not-built`: 0
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0051 LEDGER.tsv` -> `OK X43-0051 rows=9`

## Leads by Confidence

1. **`X43-0051-01`** (`xen/drivers/passthrough/amd/iommu_init.c:1604`, `amd_iommu_suspend`) — **defect: high**, **trigger under Qubes defaults: medium**
   - Unconditionally calls `amd_iommu_crash_shutdown()` -> `disable_iommu()` (`IommuEn = 0`), turning off AMD IOMMU DMA translation and interrupt remapping during ACPI S3 suspend and S5 poweroff even when `force_iommu` is set (automatically set on AMD x2APIC systems via `xen/arch/x86/apic.c:884-885`, unlike Intel VT-d's `vtd_suspend()` at `vtd/iommu.c:3006-3010`, commit `3890bbbfc3`). Under Qubes defaults, `qubes.SuspendPre` runs inside the untrusted driver domain (`sys-net`/`sys-usb`) and failures/timeouts are ignored (`qubesvm.py:2158-2170`), `xen_pcibk_suspend_noirq` leaves devices in D0 unless opt-in `qubes_exp_pm_suspend` is enabled, and `xen_pcibk_pci_driver` has no `.shutdown` callback so `pci_clear_master()` is not called on S5 (`drivers/pci/pci-driver.c:578-580`). Same in `r44` and upstream Xen 4.23-unstable (`119f9b8f47`); also recorded in `/srv/qubes-lab/tracker/work/XF44-0155/` (`X44-0155-01`).

2. **`X43-0051-02`** (`xen/drivers/passthrough/amd/iommu_init.c:1629`, `amd_iommu_resume`) — **defect: high**, **trigger under Qubes defaults: low**
   - `amd_iommu_resume()` is the only runtime caller of `enable_iommu()` (`869-935`) after `iommu->msi.irq > 0`. On AMD x2APIC platforms (`iommu->ctrl.int_cap_xt_en == 1`), `enable_iommu()` acquires non-recursive `iommu->lock` (`873`), acquires `desc->lock` (`895`, inverting `desc->lock -> iommu->lock`), and calls `set_x2apic_affinity(desc, NULL)` (`899`), which acquires `iommu->lock` again (`523`), deterministically deadlocking CPU 0 on S3 resume. In `r43` specifically (fixed in `r44` by `83187a21fd`, unfixed in Xen 4.19.6), `enable_iommu()` line `911` also calls stray `amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED)` after `pos` was set to `MSI_TYPE_IOMMU (2)` (`773`), corrupting PCI config offset `4` (`PCI_COMMAND`). Also `disable_iommu(iommu)` (`1628`) is a no-op once `amd_iommu_suspend()` cleared `iommu->enabled = 0`. Deadlock is same in `r44` and upstream (`119f9b8f47`), also recorded in `XF44-0155` (`X44-0155-02`); the stray `amd_iommu_msi_enable()` is `r43`-only.

3. **`X43-0051-03`** (`xen/drivers/passthrough/amd/iommu_init.c:1629`, `amd_iommu_resume`) — **defect: high**, **trigger under Qubes defaults: low**
   - `enable_iommu()` calls `set_iommu_{command_buffer,event_log,ppr_log}_control(..., IOMMU_CONTROL_ENABLED)` (`914, 918, 921`), which zero hardware MMIO HEAD/TAIL registers (`216-217, 269-270, 286-287`) without resetting software `iommu->cmd_buffer.tail`, `iommu->event_log.head`, or `iommu->ppr_log.head` (unlike `iommu_reset_log()` at `406`). On S3 resume (when `!int_cap_xt_en` or after fixing `X43-0051-02`), if `cmd_buffer.tail == cmd_buffer.size - 16`, the first `send_iommu_command()` wraps `tail` to `0 == HEAD` and hangs forever with IRQs off; otherwise hardware replays stale commands in `[0 .. old_tail)`, and non-zero `event_log.head` (advanceable by driver-domain DMA faults before suspend) causes `iommu_read_log()` to spin 1 ms and drop post-resume fault handling. Same in `r44` and upstream (`119f9b8f47`), also recorded in `XF44-0155` (`X44-0155-03`).

## Assessment of `scope.tsv` Reachability Note and Class

- `scope.tsv` classifies all of `xen/drivers/passthrough/amd/iommu_init.c` as class `G` ("PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device").
- That file-level class is driven by runtime fault/interrupt handlers earlier in the file (chunk `X43-0050`, lines `1-1475`). For chunk `X43-0051` (`1476-1657`) specifically, **no function is directly callable by a guest, stub domain, or driver domain**:
  - `amd_iommu_init` (`1477-1522`) and `amd_iommu_init_late` (`1524-1561`) are `__init` boot-only (class `BOOT`).
  - `amd_iommu_quiesce` (`1642-1657`) and the kexec path to `amd_iommu_crash_shutdown` (`1609-1615`) are host reboot/kexec-crash paths (`CONFIG_KEXEC` is unset in Qubes `xen/.config`; class `D0`).
  - `amd_iommu_suspend`, `amd_iommu_resume`, `invalidate_all_domain_pages`, `_invalidate_all_devices`, and `invalidate_all_devices` are entered exclusively through dom0's `XENPF_enter_acpi_sleep` hypercall (`xsm_platform_op(XSM_PRIV)` at `xen/arch/x86/platform_hypercall.c:229`; class `D0` for invocation).
- Despite dom0-only invocation, `amd_iommu_suspend` and `amd_iommu_resume` remain security-relevant to driver-domain isolation across normal Qubes host S3/S5 transitions (`X43-0051-01` exposes host RAM to active DMA from passed-through `sys-net`/`sys-usb` PCI devices, and `X43-0051-03` is affected by pre-suspend driver-domain IOMMU flushes and DMA faults).

## Models Used

- All steps in this lane (source audit of all 9 functions, caller/callee tracing, bug-class checklist, `r43`/`r44`/upstream diff and duplicate/variant analysis, and deliverables authoring) ran on **`ai-gateway/gemini/gemini-4-neon`** (reasoning level `xhigh`), with no subagents and no refusal fallbacks.
