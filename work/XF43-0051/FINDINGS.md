# Findings — Chunk X43-0051

Chunk: `X43-0051` (`r43`, `xen/drivers/passthrough/amd/iommu_init.c:1476-1657`, Xen 4.19.6 + Qubes `release4.3` rel 9).

---

## LEAD X43-0051-01 | xen/drivers/passthrough/amd/iommu_init.c:1604 | amd_iommu_suspend unconditionally disables AMD IOMMU translation during S3/S5 ignoring force_iommu

### Path from trigger / attacker to the line
1. Dom0 initiates ACPI S3 suspend or S5 poweroff via `HYPERVISOR_platform_op(XENPF_enter_acpi_sleep)` -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:229` XSM check `xsm_platform_op(XSM_PRIV, op->cmd)`, `459-461` calls `acpi_enter_sleep()`).
2. `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:399`) schedules `enter_state_helper()` -> `enter_state()` (`power.c:193`) on CPU 0.
3. `enter_state()` pauses all domains (`freeze_domains()`, `power.c:212`), offlines non-boot CPUs (`power.c:216`), disables local IRQs (`power.c:232`), and calls `device_power_down()` (`power.c:235`).
4. `device_power_down()` (`power.c:98`) calls `iommu_suspend()` (`xen/drivers/passthrough/iommu.c:613-619`), which checks `if ( iommu_enabled )` (`615`) and dispatches `iommu_ops.suspend` = `amd_iommu_suspend` (`xen/drivers/passthrough/amd/pci_amd_iommu.c:789`).
5. `amd_iommu_suspend()` (`xen/drivers/passthrough/amd/iommu_init.c:1602-1607`) unconditionally calls `amd_iommu_crash_shutdown()` (`1604`) -> `disable_iommu(iommu)` (`1613-1614`, `937-964`) -> `set_iommu_translation_control(iommu, IOMMU_CONTROL_DISABLED)` (`958`, `191-197`), writing `iommu->ctrl.iommu_en = 0` to `IOMMU_CONTROL_MMIO_OFFSET`.
6. After `amd_iommu_suspend()` returns `0`, `lapic_suspend()` (`power.c:101`), `ACPI_FLUSH_CPU_CACHE()` (`wbinvd`, `power.c:252`), and `do_suspend_lowlevel()` / `acpi_enter_sleep_state(ACPI_STATE_S3|S5)` (`power.c:257, 262`) run while the AMD IOMMU is disabled. If `lapic_suspend()` fails (`power.c:101-102`), `device_power_down()` returns `SAVED_IOMMU` and rolls back via `device_power_up(SAVED_IOMMU)` (`power.c:239`), leaving the IOMMU disabled until `amd_iommu_resume()` finishes (which itself deadlocks on x2APIC systems, see `X43-0051-02`).

### What the attacker controls and what goes wrong
An attacker controlling a driver domain with PCI passthrough (`sys-net` or `sys-usb`) controls the state of its passed-through PCIe device(s) (Bus Master enable, DMA descriptor rings, RX/TX/command queues, or autonomous device firmware DMA) and controls what executes during Qubes's `qubes.SuspendPreAll` / `qubes.SuspendPre` qrexec hooks. Pausing the driver domain's vCPUs (`qubesvm.py:2171-2181`, `freeze_domains()` at `power.c:212`) does not stop bus-mastering DMA from physical PCIe hardware left in D0.

Quoted code (`r43`, `xen/drivers/passthrough/amd/iommu_init.c:1602-1615, 937-964, 191-197`):
```c
int cf_check amd_iommu_suspend(void)
{
    amd_iommu_crash_shutdown();

    return 0;
}

void cf_check amd_iommu_crash_shutdown(void)
{
    struct amd_iommu *iommu;

    for_each_amd_iommu ( iommu )
        disable_iommu(iommu);
}
```
```c
static void disable_iommu(struct amd_iommu *iommu)
{
    ...
    set_iommu_translation_control(iommu, IOMMU_CONTROL_DISABLED);

    iommu->enabled = 0;
    ...
}

static void set_iommu_translation_control(struct amd_iommu *iommu,
                                          bool enable)
{
    iommu->ctrl.iommu_en = enable;

    writeq(iommu->ctrl.raw, iommu->mmio_base + IOMMU_CONTROL_MMIO_OFFSET);
}
```

By contrast, Intel VT-d (`xen/drivers/passthrough/vtd/iommu.c:3006-3010`, added in commit `3890bbbfc3`, "VT-d: don't disable VT-d engine in suspend for security purpose") explicitly refuses to disable translation when `force_iommu` is set:
```c
        /* don't disable VT-d engine when force_iommu is set. */
        if ( force_iommu )
            continue;

        iommu_disable_translation(iommu);
```

Consequences:
- (`shown`) `amd_iommu_suspend()` clears `IommuEn` (`iommu->ctrl.iommu_en = 0`) on every AMD IOMMU unconditionally during ACPI S3 suspend and S5 poweroff, even when `force_iommu` is set (automatically set on AMD x2APIC systems by `xen/arch/x86/apic.c:884-885`, or via `iommu=required`/`iommu=force`).
- (`shown`) Clearing `IommuEn` disables both AMD IOMMU DMA translation and interrupt remapping before `lapic_suspend()`, `wbinvd`, and ACPI sleep-register transition complete.
- (`inferred`) Any passed-through PCIe device left active in D0 with Bus Master enabled by a compromised driver domain (`sys-net`/`sys-usb`) has an untranslated DMA read/write window against all host physical memory (Xen hypervisor, S3 wakeup code/tables, dom0 kernel, and all qubes' RAM, which remains powered across S3) between `amd_iommu_suspend()` and actual platform power transition (or longer if `lapic_suspend()` fails or S3 entry aborts).

### Preconditions under Qubes defaults and unknowns
- Hardware: AMD platform using AMD-Vi (`iommu_init_ops` = AMD IOMMU).
- Domain type: HVM driver domain (`sys-net` or `sys-usb`) with at least one passed-through PCI device.
- XSM: XSM is disabled (`# CONFIG_XSM is not set` in `xen/.config`); only dom0 passes `xsm_platform_op(XSM_PRIV)` (`platform_hypercall.c:229`), so dom0 (normal user suspend/shutdown) must initiate ACPI S3 or S5.
- Qubes suspend/shutdown device state:
  - In `qubes-core-admin/qubes/api/internal.py:331-372` and `qubes/vm/qubesvm.py:2152-2181`, dom0 asks running qubes to run `qubes.SuspendPreAll` / `qubes.SuspendPre` (inside the untrusted driver domain; failures/timeouts are logged and ignored with "suspending anyway") and then invokes guest suspend or pauses the VM.
  - In dom0's Linux kernel (`qubes-linux-kernel/xen-pciback-pm-suspend.patch`, Patch63 in `kernel.spec.in:152`), `xen_pcibk_suspend_noirq()` only calls `pci_prepare_to_sleep()` when the per-device experimental opt-in `qubes_exp_pm_suspend` is enabled; by default (`dev_data->pm_suspend == 0`) it only calls `pci_save_state()` and leaves passed-through devices in D0.
  - `xen_pcibk_pci_driver` has no `.shutdown` callback; on S5 poweroff (`drivers/pci/pci-driver.c:578-580`), Linux does not call `pci_clear_master()` when `!kexec_in_progress`.
- Could not establish from source alone: exact hardware duration of the pre-S3/pre-S5 DMA window on specific AMD platforms (time from `amd_iommu_suspend()` through `lapic_suspend()`, `wbinvd`, and firmware S3/S5 power cut), and whether specific platform firmware/SMM gates PCIe upstream transactions immediately upon PM1a_CNT write.

### Decisive observation for a lab test
On an AMD Qubes host (or nested KVM/QEMU AMD-Vi guest with an emulated DMA-capable PCI device assigned to a driver domain) running with `force_iommu = 1` (either via default x2APIC or `iommu=required`):
1. Log the AMD IOMMU Control Register (`IOMMU_CONTROL_MMIO_OFFSET`, bit 0 `IommuEn`) immediately before and after `amd_iommu_suspend()` during S3/S5 entry, and confirm `IommuEn` transitions from `1` to `0` despite `force_iommu == 1`.
2. Observe whether an active DMA write from a passed-through PCI device targeting an unmapped host physical address (outside the driver domain's IOMMU page tables, which faults with `IO_PAGE_FAULT` before `amd_iommu_suspend()`) succeeds into host RAM after `amd_iommu_suspend()` clears `IommuEn = 0` and before platform power-off.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable): `git log -L :amd_iommu_suspend:xen/drivers/passthrough/amd/iommu_init.c` shows `amd_iommu_suspend()` is unchanged since commit `6e07e93194` ("AMD IOMMU: Add suspend and resume support for amd iommu.") aside from return type (`f4a305bad6`) and `cf_check` (`991a06d71a`). Not fixed upstream.
- `xsa-history.tsv`: no XSA covers `amd_iommu_suspend()`.
- Tracker (`/srv/qubes-lab/tracker`): already identified in the corresponding `r44` chunk review `/srv/qubes-lab/tracker/work/XF44-0155/` as `X44-0155-01`; no entry in `/srv/qubes-lab/tracker/docs/submissions.md`.

### Comparison with r44
Identical code in `r44` (`xen/drivers/passthrough/amd/iommu_init.c:1580-1585`).

### Variants
- `xenidx.py similar r43:xen/drivers/passthrough/amd/iommu_init.c:amd_iommu_suspend`:
  - `xen/drivers/passthrough/vtd/iommu.c:vtd_suspend` (`2980-3021`): checked; explicitly checks `if ( force_iommu ) continue;` (`3007`) before `iommu_disable_translation(iommu)` (`3010`), so Intel VT-d does NOT have this bug when `force_iommu` is set (note: when `force_iommu == 0`, e.g. x2APIC disabled and no `iommu=required`, `vtd_suspend` also disables VT-d).
  - `xen/drivers/passthrough/amd/iommu_init.c:amd_iommu_crash_shutdown` (`1609-1615`) and `xen/drivers/passthrough/vtd/iommu.c:vtd_crash_shutdown` (`3023-3042`): both gated by `iommu_crash_disable` (`xen/drivers/passthrough/iommu.c:650`), which defaults to `false` and cannot be enabled in Qubes (`# CONFIG_KEXEC is not set`).
  - `xen/drivers/passthrough/amd/iommu_init.c:amd_iommu_quiesce` (`1642-1657`): checked; only disables IOMMU interrupts (`int_cap_xt_en = false` or MSI disable) and leaves `iommu_en` enabled.
- `xenidx.py query --tree r43 "disable IOMMU translation during ACPI suspend ignoring force_iommu"`:
  - Top hits (`iommu_suspend`, `disable_iommu`, `vtd_suspend`, `iommu_quiesce`, `amd_iommu_quiesce`, `amd_iommu_suspend`, `iommu_setup`) all checked; no other suspend path disables IOMMU translation while ignoring `force_iommu`.

### Optional features, modes, and parameters
- `force_iommu` (`iommu=required` / `iommu=force`): Qubes `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`) does not pass `iommu=required`, so `force_iommu` starts `false` unless set by Xen boot; however, `x2apic_bsp_setup()` (`xen/arch/x86/apic.c:884-885`) sets `force_iommu = 1` automatically whenever `iommu_x2apic_enabled` is true (default on modern AMD systems because `opt_x2apic = true` at `apic.c:82`). Guest cannot change it. Note `amd_iommu_suspend()` disables the IOMMU regardless of `force_iommu`.
- `qubes_exp_pm_suspend` (dom0 `xen-pciback` sysfs knob, `qubes-linux-kernel/xen-pciback-pm-suspend.patch`): defaults to `0` (disabled) per device. Guest cannot change it.
- ACPI S3 sleep support on AMD host (vs S0ix): depends on platform firmware / Qubes host config (`unknown` per-model prevalence; S5 shutdown also enters `enter_state(ACPI_STATE_S5)` -> `amd_iommu_suspend()`). Guest cannot change it.

### Ratings
- `defect: high` — Unconditionally turns off AMD IOMMU DMA and interrupt remapping during S3/S5 suspend even when `force_iommu` is enabled, directly violating the security invariant that Intel VT-d enforces in `vtd_suspend()` (`3890bbbfc3`).
- `trigger under Qubes defaults: medium` — Requires dom0 to initiate a normal S3 suspend or S5 poweroff (not directly triggerable by a guest), after which a compromised driver domain (`sys-net`/`sys-usb`) has full control over keeping its passed-through PCI device's DMA active across `qubes.SuspendPre` and `xen-pciback`'s default D0 behavior.

---

## LEAD X43-0051-02 | xen/drivers/passthrough/amd/iommu_init.c:1629 | amd_iommu_resume triggers iommu->lock self-deadlock and r43-only bogus PCI config write in enable_iommu under x2APIC

### Path from trigger to the line
1. Dom0 initiates ACPI S3 suspend via `HYPERVISOR_platform_op(XENPF_enter_acpi_sleep)` -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:229, 460`) -> `acpi_enter_sleep()` (`power.c:399`) -> `enter_state()` (`power.c:193`).
2. On S3 wakeup (or `device_power_down()` rollback after `lapic_suspend()` fails), `enter_state()` (`power.c:239, 274`) calls `device_power_up()` (`power.c:116`) -> `iommu_resume()` (`xen/drivers/passthrough/iommu.c:621-625`) -> `amd_iommu_resume()` (`xen/drivers/passthrough/amd/iommu_init.c:1617-1640`).
3. `amd_iommu_resume()` calls `disable_iommu(iommu)` (`1628`) and then `enable_iommu(iommu)` (`1629`, defined at `iommu_init.c:869-935`).
4. Inside `enable_iommu(iommu)`:
   - Line `873`: acquires non-recursive `spin_lock_irqsave(&iommu->lock, flags)`.
   - Line `891`: checks `if ( iommu->msi.irq > 0 )` — true on S3 resume (unlike early x2APIC boot in `amd_iommu_init(true)` -> `amd_iommu_init_one(iommu, false)` where `iommu->msi.irq == 0`).
   - Line `895`: acquires `spin_lock(&desc->lock)`.
   - Line `897-899`: when `iommu->ctrl.int_cap_xt_en` is set (AMD x2APIC mode), calls `set_x2apic_affinity(desc, NULL)`.
   - Inside `set_x2apic_affinity()` (`iommu_init.c:501-527`): `set_desc_affinity(desc, NULL)` (`xen/arch/x86/irq.c:910-939`) returns CPU 0's APIC ID (`!= BAD_APICID`), and line `523` executes `spin_lock_irqsave(&iommu->lock, flags)`.
   - Additionally in `r43`, line `911` of `enable_iommu()` unconditionally executes `amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED)` after `set_iommu_interrupt_handler()` (`773`) already set `iommu->msi.msi_attrib.pos = MSI_TYPE_IOMMU` (`2`).

### What the attacker controls and what goes wrong
No untrusted guest input is needed or accepted; this is a clear dom0-triggered S3 resume bug on AMD x2APIC systems (included per the prompt instruction to note clear dom0-only bugs).

Quoted code (`r43`, `xen/drivers/passthrough/amd/iommu_init.c:1617-1633, 869-915, 501-527`):
```c
void cf_check amd_iommu_resume(void)
{
    struct amd_iommu *iommu;
    bool invalidate_all = true;

    for_each_amd_iommu ( iommu )
    {
       /*
        * To make sure that iommus have not been touched 
        * before re-enablement
        */
        disable_iommu(iommu);
        enable_iommu(iommu);
        if ( !iommu->features.flds.ia_sup )
            invalidate_all = false;
    }
```
```c
static void enable_iommu(struct amd_iommu *iommu)
{
    unsigned long flags;

    spin_lock_irqsave(&iommu->lock, flags);
    ...
    if ( iommu->msi.irq > 0 )
    {
        struct irq_desc *desc = irq_to_desc(iommu->msi.irq);

        spin_lock(&desc->lock);

        if ( iommu->ctrl.int_cap_xt_en )
        {
            set_x2apic_affinity(desc, NULL);
            spin_unlock(&desc->lock);
        }
        else
        {
            set_msi_affinity(desc, NULL);
            spin_unlock(&desc->lock);

            amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED);
        }
    }

    amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED);
```
```c
static void cf_check set_x2apic_affinity(
    struct irq_desc *desc, const cpumask_t *mask)
{
    ...
    spin_lock_irqsave(&iommu->lock, flags);
    writeq(ctrl.raw, iommu->mmio_base + IOMMU_XT_INT_CTRL_MMIO_OFFSET);
    writeq(ctrl.raw, iommu->mmio_base + IOMMU_XT_PPR_INT_CTRL_MMIO_OFFSET);
    spin_unlock_irqrestore(&iommu->lock, flags);
}
```

Consequences:
- (`shown`) Recursive self-deadlock on `iommu->lock` (`enable_iommu:873` -> `set_x2apic_affinity:523`): CPU 0 spins forever with IRQs disabled on S3 resume whenever `iommu->ctrl.int_cap_xt_en` is set (`spin_debug_disable()` in `power.c:233` only disables debug checks, not ticket spinlock blocking), permanently hanging the host before the IOMMU is re-enabled.
- (`shown`) Lock-order inversion: `enable_iommu` acquires `iommu->lock` (`873`) then `desc->lock` (`895`), whereas `amd_iommu_init_late` (`1546-1548`), `iommu_msi_mask`/`unmask` (`422, 433`), and `set_x2apic_affinity` acquire `desc->lock` before `iommu->lock`.
- (`shown`, **r43-only**) Stray `amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED)` at `enable_iommu:911` (fixed in `r44` by commit `83187a21fd`, unfixed in `r43` Xen 4.19.6): in XT mode after `set_iommu_interrupt_handler()` (`773`) sets `iommu->msi.msi_attrib.pos = MSI_TYPE_IOMMU` (`2`, `xen/arch/x86/include/asm/msi.h:136`), reaching line `911` calls `__msi_set_enable(..., pos=2, 1)` (`xen/arch/x86/msi.c:267-277`), performing a read-modify-write at PCI config offset `2 + PCI_MSI_FLAGS (2) = 4` (`PCI_COMMAND`) and setting bit 0 (`PCI_COMMAND_IO`) on the IOMMU PCI device (and during early XT boot via `amd_iommu_init:1508` -> `amd_iommu_init_one`, line `911` enables PCI MSI before any IRQ/vector is configured).
- (`shown`) `disable_iommu(iommu)` at `amd_iommu_resume:1628` exits immediately at `943` (`if ( unlikely(!iommu->enabled) ) goto out;`) because `amd_iommu_suspend()` already cleared `iommu->enabled = 0`, so it does not actually disable hardware if S3 firmware touched the IOMMU before returning to Xen.

### Preconditions under Qubes defaults and unknowns
- Hardware: AMD platform with IOMMU x2APIC/XT support (`iommu->features.flds.ga_sup && iommu->features.flds.xt_sup`, true on modern AMD Ryzen/EPYC Zen2+ platforms) and x2APIC enabled (`opt_x2apic = true` default in `xen/arch/x86/apic.c:82`).
- Trigger: Dom0 S3 suspend/resume (`XENPF_enter_acpi_sleep`, `XSM_PRIV`); no untrusted domain can trigger it.
- Unknown: whether specific AMD BIOS/UEFI platforms leave the IOMMU enabled across S3 (making line `1628`'s no-op observable separately from the deadlock).

### Decisive observation for a lab test
On an AMD Qubes 4.3.2 host (or nested KVM/QEMU AMD-Vi guest with XT/x2APIC enabled) running `r43` Xen 4.19.6:
1. Trigger ACPI S3 suspend and wake the host while capturing serial console output (or GDB stub / NMI backtrace).
2. Observe CPU 0 spinning indefinitely inside `_spin_lock_irqsave` called from `set_x2apic_affinity` <- `enable_iommu` <- `amd_iommu_resume` <- `iommu_resume` <- `device_power_up` <- `enter_state`, never reaching `"Finishing wakeup from ACPI S3 state."` (`power.c:278`).
3. If `set_x2apic_affinity` is bypassed (or `dest == BAD_APICID`), observe PCI config offset `0x04` (`PCI_COMMAND`) of the AMD IOMMU device having bit 0 (`PCI_COMMAND_IO`) written by `enable_iommu:911` in `r43`.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):
  - `set_x2apic_affinity()` (`488-514`) and `enable_iommu()` (`855-895`) still have the exact `iommu->lock` self-deadlock on S3 resume (introduced in `d9e49d1afe`, "AMD/IOMMU: adjust setup of internal interrupt for x2APIC mode"). Not fixed upstream.
  - The stray `amd_iommu_msi_enable()` (`r43` line `911`) WAS fixed upstream in commit `83187a21fd` (2025-02-04, "AMD/IOMMU: drop stray MSI enabling"), present in Xen 4.20+ / `r44`, NOT backported to `r43` (Xen 4.19.6-9).
- `xsa-history.tsv`: no XSA covers this deadlock or `83187a21fd`.
- Tracker (`/srv/qubes-lab/tracker`): the `iommu->lock` deadlock and no-op `disable_iommu` were recorded in `/srv/qubes-lab/tracker/work/XF44-0155/` as `X44-0155-02`; the `r43`-only stray `amd_iommu_msi_enable()` at `911` is not in `XF44-0155` because `r44` has commit `83187a21fd`. Not in `/srv/qubes-lab/tracker/docs/submissions.md`.

### Comparison with r44
- The `iommu->lock` self-deadlock (`amd_iommu_resume` -> `enable_iommu` -> `set_x2apic_affinity`) and no-op `disable_iommu()` are identical in `r44` (`1595-1618`, `855-918`, `488-514`).
- The stray `amd_iommu_msi_enable()` at `r43:911` is absent in `r44` (removed by `83187a21fd`).

### Variants
- `xenidx.py similar r43:xen/drivers/passthrough/amd/iommu_init.c:amd_iommu_resume`:
  - `xen/drivers/passthrough/vtd/iommu.c:vtd_resume` (`3044-3081`): checked; writes `DMAR_FEDATA_REG`/`DMAR_FEADDR_REG`/`DMAR_FEUADDR_REG` directly under `iommu->register_lock` without calling `set_msi_affinity` or any nested locking callback, so Intel VT-d does NOT suffer from this deadlock.
  - `xen/drivers/passthrough/amd/iommu_init.c:amd_iommu_init_late` (`1524-1561`): checked; acquires only `desc->lock` (`1546`) before calling `set_x2apic_affinity` (`1548`), not `iommu->lock`.
  - `xen/drivers/passthrough/amd/iommu_init.c:amd_iommu_adjust_irq_affinities` (`829`): checked; acquires `desc->lock` only, not `iommu->lock`.
- `xenidx.py query --tree r43 "reset ring buffer head and tail pointers when re-enabling IOMMU on S3 resume"`: checked top hits (`amd_iommu_resume`, `iommu_resume`, `iommu_reset_log`, `vtd_resume`, `enable_iommu`); no other x2APIC affinity deadlock found.

### Optional features, modes, and parameters
- `x2apic` (`opt_x2apic`, `xen/arch/x86/apic.c:82`): defaults to `true` in Xen; Qubes `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`) does not disable it. Guest cannot change it.
- AMD IOMMU XT + GA support (`ga_sup && xt_sup`): hardware capability on modern AMD Ryzen/EPYC platforms. Guest cannot change it.

### Ratings
- `defect: high` — 100% deterministic host hang (self-deadlock on `iommu->lock`) on AMD x2APIC S3 resume, plus `r43`-only PCI `PCI_COMMAND` register corruption via `pos = MSI_TYPE_IOMMU`.
- `trigger under Qubes defaults: low` — Triggered only by dom0 ACPI S3 resume (`XSM_PRIV`), not directly triggerable by any untrusted qube, stub domain, or driver domain.

---

## LEAD X43-0051-03 | xen/drivers/passthrough/amd/iommu_init.c:1629 | amd_iommu_resume zeroes hardware ring HEAD/TAIL without resetting software cmd_buffer.tail and event/ppr_log.head

### Path from trigger / attacker to the line
1. Prior to host S3 suspend, normal IOMMU command submissions (including page-table flushes triggered by guest/driver-domain memory/grant mapping changes) advance `iommu->cmd_buffer.tail` (`xen/drivers/passthrough/amd/iommu_cmd.c:50`), and DMA page faults from a passed-through PCI device (which an untrusted driver domain `sys-net`/`sys-usb` can trigger at will by issuing invalid DMA) advance `iommu->event_log.head` (`xen/drivers/passthrough/amd/iommu_init.c:356-358`, while clearing `entry[1] = 0` at line `354`).
2. Dom0 initiates S3 suspend and resumes: `do_platform_op(XENPF_enter_acpi_sleep)` (`platform_hypercall.c:229, 460`) -> `acpi_enter_sleep()` (`power.c:399`) -> `enter_state()` (`power.c:239, 274`) -> `device_power_up()` (`power.c:116`) -> `iommu_resume()` (`iommu.c:624`) -> `amd_iommu_resume()` (`iommu_init.c:1617-1640`).
3. `amd_iommu_resume()` calls `enable_iommu(iommu)` (`1629`), which calls:
   - `set_iommu_command_buffer_control(iommu, IOMMU_CONTROL_ENABLED)` (`914` -> `210-223`): writes `0` to `IOMMU_CMD_BUFFER_HEAD_OFFSET` and `IOMMU_CMD_BUFFER_TAIL_OFFSET` (`216-217`), leaving `iommu->cmd_buffer.tail` non-zero.
   - `set_iommu_event_log_control(iommu, IOMMU_CONTROL_ENABLED)` (`918` -> `263-278`): writes `0` to `IOMMU_EVENT_LOG_HEAD_OFFSET` and `IOMMU_EVENT_LOG_TAIL_OFFSET` (`269-270`), leaving `iommu->event_log.head` non-zero.
   - `set_iommu_ppr_log_control(iommu, IOMMU_CONTROL_ENABLED)` (`921` -> `280-298`): writes `0` to `IOMMU_PPR_LOG_HEAD_OFFSET` and `IOMMU_PPR_LOG_TAIL_OFFSET` (`286-287`), leaving `iommu->ppr_log.head` non-zero.
4. Immediately afterward, `enable_iommu()` (`934`, when `ia_sup`) calls `amd_iommu_flush_all_caches(iommu)` -> `send_iommu_command()` (`iommu_cmd.c:26-55`), or `amd_iommu_resume()` (`1637-1638`, when `!ia_sup`) calls `invalidate_all_devices()` / `invalidate_all_domain_pages()` -> `send_iommu_command()`. After resume completes, the next DMA fault triggers `iommu_read_log()` (`iommu_init.c:301-368`).

### What the attacker controls and what goes wrong
An untrusted driver domain (`sys-net`/`sys-usb`) can advance `iommu->event_log.head` to any non-zero slot before S3 suspend by generating DMA faults (and can advance `iommu->cmd_buffer.tail` via normal IOMMU flushes). Dom0 must initiate S3 suspend/resume.

Quoted code (`r43`, `xen/drivers/passthrough/amd/iommu_init.c:210-223, 263-278, 322-362` and `iommu_cmd.c:34-52`):
```c
static void set_iommu_command_buffer_control(struct amd_iommu *iommu,
                                             bool enable)
{
    /* Reset head and tail pointer manually before enablement */
    if ( enable )
    {
        writeq(0, iommu->mmio_base + IOMMU_CMD_BUFFER_HEAD_OFFSET);
        writeq(0, iommu->mmio_base + IOMMU_CMD_BUFFER_TAIL_OFFSET);
    }

    iommu->ctrl.cmd_buf_en = enable;

    writeq(iommu->ctrl.raw, iommu->mmio_base + IOMMU_CONTROL_MMIO_OFFSET);
}
```
```c
/* iommu_cmd.c:34-52 */
    tail = iommu->cmd_buffer.tail + sizeof(cmd_entry_t);
    if ( tail == iommu->cmd_buffer.size )
        tail = 0;

    while ( tail == (readl(iommu->mmio_base +
                           IOMMU_CMD_BUFFER_HEAD_OFFSET) &
                     IOMMU_RING_BUFFER_PTR_MASK) )
    {
        printk_once(XENLOG_ERR "AMD IOMMU %pp: no cmd slot available\n",
                    &PCI_SBDF(iommu->seg, iommu->bdf));
        cpu_relax();
    }

    memcpy(iommu->cmd_buffer.buffer + iommu->cmd_buffer.tail,
           cmd, sizeof(cmd_entry_t));

    iommu->cmd_buffer.tail = tail;

    writel(tail, iommu->mmio_base + IOMMU_CMD_BUFFER_TAIL_OFFSET);
```
```c
/* iommu_init.c:322-358 (iommu_read_log) */
    tail = readl(iommu->mmio_base + tail_offest) & IOMMU_RING_BUFFER_PTR_MASK;

    while ( tail != log->head )
    {
        uint32_t *entry = log->buffer + log->head;
        unsigned int count = 0;
        unsigned int code = MASK_EXTR(entry[1], IOMMU_EVENT_CODE_MASK);

        while ( unlikely(code == 0) )
        {
            if ( unlikely(++count == IOMMU_LOG_ENTRY_TIMEOUT) )
            {
                AMD_IOMMU_DEBUG("AMD-Vi: No entry written to %s Log\n",
                                log == &iommu->event_log ? "Event" : "PPR");
                goto out;
            }
            udelay(1);
            code = MASK_EXTR(ACCESS_ONCE(entry[1]), IOMMU_EVENT_CODE_MASK);
        }
```
Contrast `iommu_reset_log()` (`iommu_init.c:405-408`), which properly zeroes `log->head = 0` before calling `ctrl_func(iommu, IOMMU_CONTROL_ENABLED)`.

Consequences:
- (`shown`) **Infinite host hang on S3 resume**: if `iommu->cmd_buffer.tail == iommu->cmd_buffer.size - sizeof(cmd_entry_t)` (`size - 16`) at suspend time, the first `send_iommu_command()` during `amd_iommu_resume()` wraps `tail` to `0`, matches hardware `HEAD == 0` while hardware `TAIL == 0` (so the IOMMU will never consume commands or advance `HEAD`), and spins forever in `iommu_cmd.c:38-45` with `iommu->lock` held and IRQs disabled.
- (`shown`) **Stale command-buffer replay**: when `0 < iommu->cmd_buffer.tail < cmd_buffer.size - 16`, `send_iommu_command()` writes the new command at `old_tail` and programs hardware `TAIL = old_tail + 16` while hardware `HEAD == 0`, causing the IOMMU to re-execute every stale command in `cmd_buffer.buffer[0 .. old_tail)` (including stale `COMPLETION_WAIT` writes to previously used `poll_slot` physical addresses and stale invalidations).
- (`shown`) **Broken event/PPR log handling and 1 ms tasklet stalls**: when `iommu->event_log.head != 0` at suspend, after resume hardware writes new fault entries starting at offset `0` (`TAIL = 16`), while `iommu_read_log()` reads `log->buffer + old_head` where `entry[1]` was cleared to `0` (`354`). `iommu_read_log()` spins `IOMMU_LOG_ENTRY_TIMEOUT` (1000 × `udelay(1)` = 1 ms) and exits at `goto out;` without processing the real fault at offset `0` or advancing `log->head`, breaking fault logging and `pci_check_disable_device()` (`592`) on subsequent DMA faults.

### Preconditions under Qubes defaults and unknowns
- Hardware: AMD platform with AMD-Vi.
- Reaching past `X43-0051-02`: requires either `iommu->ctrl.int_cap_xt_en == 0` (e.g., `x2apic=0` on Xen cmdline or older AMD IOMMU lacking `ga_sup`/`xt_sup`) OR a fix for `X43-0051-02`.
- Trigger: Dom0 S3 suspend/resume (`XENPF_enter_acpi_sleep`, `XSM_PRIV`).
- Exact `cmd_buffer.tail == size - 16` alignment depends on the total number of IOMMU commands issued prior to suspend (1-in-`cmd_buffer.entries` chance organically, or influenced by guest/driver-domain map/unmap flushes); stale command replay occurs on essentially every S3 resume (`cmd_buffer.tail != 0`), and event-log desync occurs whenever at least one DMA fault occurred prior to suspend.

### Decisive observation for a lab test
On an AMD Xen 4.19.6 host with `x2apic=0` (or with `X43-0051-02` patched):
1. Before S3 suspend, inspect `iommu->cmd_buffer.tail` and trigger one DMA fault from a passed-through device so `iommu->event_log.head != 0`.
2. Perform S3 suspend and resume:
   - When `cmd_buffer.tail == cmd_buffer.size - 16`, observe Xen print `"AMD IOMMU ...: no cmd slot available"` once and hang forever in `send_iommu_command()` during `amd_iommu_resume()`.
   - When `0 < cmd_buffer.tail < cmd_buffer.size - 16`, observe hardware `CMD_BUFFER_HEAD` jump from `0` through `[0 .. old_tail)` replaying old buffer contents, and observe post-resume DMA faults timing out in `iommu_read_log()` (`"AMD-Vi: No entry written to Event Log"`) instead of being parsed and logged.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `set_iommu_command_buffer_control()`, `set_iommu_event_log_control()`, and `set_iommu_ppr_log_control()` still zero only the MMIO HEAD/TAIL registers without resetting `cmd_buffer.tail`, `event_log.head`, or `ppr_log.head`. Not fixed upstream.
- `xsa-history.tsv`: `XSA-373` (`df242851ddc9`) resized the command buffer to prevent stalls under load, but did not fix the S3 resume pointer desync.
- Tracker (`/srv/qubes-lab/tracker`): recorded in `/srv/qubes-lab/tracker/work/XF44-0155/` as `X44-0155-03`; not in `/srv/qubes-lab/tracker/docs/submissions.md`.

### Comparison with r44
Identical code in `r44` (`set_iommu_command_buffer_control`, `set_iommu_event_log_control`, `set_iommu_ppr_log_control`, `enable_iommu`, `amd_iommu_resume`, and `send_iommu_command`).

### Variants
- `xenidx.py similar r43:xen/drivers/passthrough/amd/iommu_init.c:amd_iommu_resume` and `xenidx.py query --tree r43 "reset ring buffer head and tail pointers when re-enabling IOMMU on S3 resume"`:
  - `xen/drivers/passthrough/vtd/iommu.c:vtd_resume` (`3044-3081`) -> `init_vtd_hw(true)` -> `enable_qinval()` (`xen/drivers/passthrough/vtd/qinval.c:392-466`): checked; VT-d zeroes `DMAR_IQT_REG` (`454`) and `qinval_next_index()` (`qinval.c:53`) reads `DMAR_IQT_REG` directly from hardware instead of keeping a cached software tail, so Intel VT-d does NOT have this desync bug.
  - `xen/drivers/passthrough/amd/iommu_init.c:iommu_reset_log` (`371-409`): checked; explicitly sets `log->head = 0` at `406` before calling `ctrl_func(iommu, IOMMU_CONTROL_ENABLED)`, confirming the missing reset in `enable_iommu()` / `set_iommu_*_control()`.

### Optional features, modes, and parameters
- `x2apic` (`opt_x2apic`, `xen/arch/x86/apic.c:82`): defaults to `true` (Qubes does not override it in `qubes-anaconda/qubesos.conf:56`). On modern AMD systems with XT support, `X43-0051-02` deadlocks earlier in `enable_iommu()` unless `x2apic=0` is configured or `X43-0051-02` is fixed; on older AMD systems without XT (`!ga_sup || !xt_sup`), `int_cap_xt_en` is `false` and `X43-0051-03` is reached directly on S3 resume. Guest cannot change it.
- PPR log (`iommu->features.flds.ppr_sup`): hardware feature flag (`ppr_log.head` suffers the same missing reset when supported). Guest cannot change it.

### Ratings
- `defect: high` — Unconditionally leaves software ring pointers desynchronized from zeroed hardware MMIO HEAD/TAIL registers on S3 resume, causing deterministic hang (`tail == size - 16`), stale command replay, and broken event-log fault handling.
- `trigger under Qubes defaults: low` — Requires dom0-initiated S3 resume (`XSM_PRIV`) and either `!int_cap_xt_en` (`x2apic=0` or non-XT hardware) or a fix for `X43-0051-02`, though an untrusted driver domain can advance `event_log.head` via DMA faults and influence `cmd_buffer.tail` prior to suspend.
