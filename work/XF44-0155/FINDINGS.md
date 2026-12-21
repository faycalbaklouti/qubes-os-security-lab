# Findings — X44-0155

Chunk: `X44-0155` | Tree: `r44` | File: `xen/drivers/passthrough/amd/iommu_init.c:1501-1635`.

## LEAD X44-0155-01 | xen/drivers/passthrough/amd/iommu_init.c:1582 | amd_iommu_suspend unconditionally disables AMD IOMMU (IommuEn=0) ignoring force_iommu

- **Path from attacker to the line:**
  - Dom0 initiates ACPI S3 suspend or S5 poweroff (routine host action in Qubes OS):
    1. Dom0 Linux calls `xen_acpi_notify_hypervisor_sleep()` / `xen_acpi_notify_hypervisor_extended_sleep()` (`drivers/xen/acpi.c:46`) -> `HYPERVISOR_platform_op(XENPF_enter_acpi_sleep)`.
    2. `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254, 502`) verifies `xsm_platform_op(XSM_PRIV, op->cmd)` and calls `acpi_enter_sleep()`.
    3. `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:330, 383`) schedules `enter_state_helper()` -> `enter_state()` (`power.c:172`).
    4. `enter_state()` freezes domains (`191`), offlines non-boot CPUs (`196`), disables IRQs (`212`), and calls `device_power_down()` (`power.c:215`).
    5. `device_power_down()` (`power.c:103`) calls `iommu_suspend()` (`xen/drivers/passthrough/iommu.c:614, 617`) -> `amd_iommu_suspend()` (`xen/drivers/passthrough/amd/iommu_init.c:1580, 1582`).
    6. `amd_iommu_suspend()` unconditionally calls `amd_iommu_crash_shutdown()` (`1587-1593`) -> `disable_iommu(iommu)` (`920-947`) -> `set_iommu_translation_control(iommu, IOMMU_CONTROL_DISABLED)` (`178-184, 941`), clearing `IommuEn = 0` in the IOMMU Control MMIO register.
  - Meanwhile, a compromised driver domain (`sys-net` or `sys-usb`) controls its passed-through PCIe device (and its PCI config writes via `xen-pcifront` -> dom0 `xen-pciback` `command_write()` at `drivers/xen/xen-pciback/conf_space_header.c:62-90`) prior to `enter_state()`.

- **What the attacker controls and what goes wrong:**
  - Quoted Xen code (`xen/drivers/passthrough/amd/iommu_init.c:1580-1593`, `941`, `178-184`):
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
    In `disable_iommu()` (`941`) -> `set_iommu_translation_control(iommu, IOMMU_CONTROL_DISABLED)` (`181-183`):
    ```c
    iommu->ctrl.iommu_en = enable;
    writeq(iommu->ctrl.raw, iommu->mmio_base + IOMMU_CONTROL_MMIO_OFFSET);
    ```
  - Contrast with Intel VT-d `vtd_suspend()` (`xen/drivers/passthrough/vtd/iommu.c:2978-2982`, added in commit `3890bbbfc3d4` `"VT-d: don't disable VT-d engine in suspend for security purpose"`):
    ```c
    /* don't disable VT-d engine when force_iommu is set. */
    if ( force_iommu )
        continue;

    iommu_disable_translation(iommu);
    ```
  - Consequences:
    - `[shown]` `amd_iommu_suspend()` never checks `force_iommu` (unlike `vtd_suspend()`) and unconditionally clears `IommuEn = 0` on every AMD IOMMU during `device_power_down()` (`power.c:103`), before `lapic_suspend()` (`106`), `ACPI_FLUSH_CPU_CACHE()` (`wbinvd`, `power.c:232`), `do_suspend_lowlevel()` (`237`), and `acpi_enter_sleep_state()` (`242` for S5, `wakeup_prot.S:31` for S3). Clearing `IommuEn` puts the AMD IOMMU into full untranslated passthrough for all upstream DMA and interrupt requests.
    - `[shown]` If `lapic_suspend()` fails (`power.c:106-107`), `enter_state()` rolls back via `device_power_up(SAVED_IOMMU)` (`power.c:215-219`), leaving AMD IOMMUs disabled until `amd_iommu_resume()` runs.
    - `[shown]` In Qubes OS dom0, `xen_pcibk_pci_driver` (`drivers/xen/xen-pciback/pci_stub.c:1044-1052`) defines neither `.driver.pm` nor `.shutdown`. During S5 poweroff, Linux `pci_device_shutdown()` (`drivers/pci/pci-driver.c:578-580`) only calls `pci_clear_master()` when `kexec_in_progress` is true, leaving `PCI_COMMAND_MASTER = 1` on passed-through devices when `enter_state(ACPI_STATE_S5)` disables the AMD IOMMU.
    - `[shown]` During S3 suspend, Qubes `QubesVM.suspend()` (`qubes-core-admin/qubes/vm/qubesvm.py:2155-2170`) runs `qubes.SuspendPre` inside the untrusted driver domain and continues `"suspending anyway"` if it fails or times out; dom0 Linux `pci_pm_suspend()` (`drivers/pci/pci-driver.c:902-904`) calls `pci_pm_default_suspend()` -> `pci_disable_enabled_device()` (`drivers/pci/pci.c:2378-2382`), which does nothing when `pci_is_enabled(dev)` (`enable_cnt > 0`) is false. In `xen-pciback` `command_write()` (`drivers/xen/xen-pciback/conf_space_header.c:77-90`), a driver domain writing `PCI_COMMAND = PCI_COMMAND_MASTER` (without `PCI_COMMAND_MEMORY | PCI_COMMAND_IO`) triggers `pci_disable_device(dev)` (setting `enable_cnt = 0`) followed immediately on lines `84-86` by `pci_set_master(dev)`, leaving `PCI_COMMAND_MASTER = 1` with `enable_cnt == 0` so dom0 Linux does not clear `PCI_COMMAND_MASTER` during S3 suspend. Independently, any PCIe device whose firmware ignores `PCI_COMMAND_MASTER` remains capable of DMA while powered.
    - `[inferred]` Because `freeze_domains()` only stops vCPUs and does not halt PCIe hardware DMA engines, any ongoing or pre-armed DMA from a passed-through device assigned to a compromised driver domain (`sys-net`/`sys-usb`) or quarantined in `dom_io` bypasses AMD IOMMU DMA translation and interrupt remapping during the window between `amd_iommu_suspend()` and chipset power removal (across `wbinvd` and ACPI sleep entry), allowing untranslated physical reads/writes to host RAM (Xen, S3 wakeup trampoline, Dom0, or other qubes).

- **Preconditions under Qubes defaults (and unknowns):**
  - Host CPU/platform: AMD platform using the AMD-Vi IOMMU driver.
  - Domain type: compromised driver domain with PCI passthrough (default `sys-net` or `sys-usb`, HVM with PV64 Linux stubdom).
  - Trigger: dom0 initiates ACPI S3 suspend or S5 shutdown (`XENPF_enter_acpi_sleep`, gated by `xsm_platform_op(XSM_PRIV)`).
  - Config: `iommu_enable = 1` (Xen default), `opt_x2apic = true` (Xen default, `xen/arch/x86/apic.c:82`), which automatically sets `force_iommu = 1` (`apic.c:845`) whenever AMD IOMMU XT/GA support is present (modern AMD Zen 2+ systems). Even when `force_iommu == 0`, the untranslated DMA window exists whenever AMD IOMMU is enabled.
  - Unknowns: exact duration of the hardware window between `writeq(..., IOMMU_CONTROL_MMIO_OFFSET)` in `amd_iommu_suspend()` and chipset PCIe power cut across specific AMD motherboard firmware/ACPI implementations, and whether specific AMD firmware requires `IommuEn` to remain set or cleared across S3 (note: VT-d has kept translation enabled on suspend under `force_iommu` since 2009).

- **Decisive observation for a lab test:**
  - On an AMD Qubes OS host (or nested KVM/QEMU AMD-Vi lab) booted with `iommu=required` (or x2APIC setting `force_iommu=1`), instrument `amd_iommu_suspend()` / `device_power_down()` or observe the AMD IOMMU Control MMIO register (`IOMMU_CONTROL_MMIO_OFFSET`, bit 0 `IommuEn`) immediately after `iommu_suspend()` returns during `XENPF_enter_acpi_sleep` (S3 or S5). Observe `IommuEn` transitioning from `1` to `0` despite `force_iommu == 1` while `PCI_COMMAND_MASTER` remains `1` on a `xen-pciback`-managed device (e.g. on S5 or after clearing MEM/IO while retaining Master via `xen-pciback`), and observe untranslated DMA completing to a host physical address outside the device's IOMMU page tables before sleep entry.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable): `git log -L :amd_iommu_suspend:xen/drivers/passthrough/amd/iommu_init.c` shows only 3 commits (`6e07e93194`, `f4a305bad6`, `991a06d71a`); `amd_iommu_suspend()` is unchanged and still lacks any `force_iommu` check.
  - `xsa-history.tsv`: lists `XSA-36`, `XSA-373`, `XSA-378`, `XSA-442`, `XSA-524` for `iommu_init.c`; none address `amd_iommu_suspend()` or `force_iommu`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory, proof, or note mentions `amd_iommu_suspend` (only `XEN-WAVE-SETUP-20261219` chunk/function tables).

- **Comparison with r43 (Xen 4.19.6):**
  - Identical code in `r43` (`xen/drivers/passthrough/amd/iommu_init.c:1602-1615`).

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_init.c:amd_iommu_suspend -k 10`:
    - `vtd_suspend` (`xen/drivers/passthrough/vtd/iommu.c:2952-2993`): checked; explicitly guards `iommu_disable_translation(iommu)` with `if ( force_iommu ) continue;` (`2978-2980`), so VT-d does NOT have this bug under `force_iommu`.
    - `vtd_crash_shutdown` (`vtd/iommu.c:2995-3014`) and `amd_iommu_crash_shutdown` (`iommu_init.c:1587-1593`): both gated on the crash path by `iommu_crash_disable` (default `false` at `iommu.c:36, 651`) and `# CONFIG_KEXEC is not set` in Qubes.
    - `amd_iommu_quiesce` (`iommu_init.c:1620-1635`): checked; only clears `int_cap_xt_en` or MSI enable and leaves `iommu_en` set.
  - `xenidx.py query --tree r44 "disable IOMMU translation during suspend ignoring force_iommu" -k 10`: returned `iommu_suspend`, `vtd_suspend`, `iommu_quiesce`, `disable_iommu`, `enable_iommu`, `amd_iommu_quiesce`, `amd_iommu_suspend`, `iommu_resume`, `iommu_disable_translation`, `iommu_setup`; only `amd_iommu_suspend` disables DMA translation during suspend without checking `force_iommu`.

- **Optional features / parameters and Qubes defaults:**
  - `iommu` (`iommu_enable`, `force_iommu`): `iommu_enable = 1` by Xen default (`xen/drivers/passthrough/iommu.c:32`). `GRUB_CMDLINE_XEN_DEFAULT` in `qubes-anaconda/qubesos.conf:56` does not pass `iommu=off` or `iommu=required`, so `force_iommu` starts at `0` unless set by x2APIC (`apic.c:845`) or user cmdline; a guest cannot change it.
  - `x2apic` (`opt_x2apic`): defaults to `true` (`xen/arch/x86/apic.c:82`), not disabled by `qubes-anaconda/qubesos.conf:56`; on AMD systems with GA+XT IOMMU support, `x2apic_bsp_setup()` sets `iommu_x2apic_enabled = true` and `force_iommu = 1` (`apic.c:844-845`); a guest cannot change it.
  - PCI passthrough (`sys-net`/`sys-usb`): enabled by default in Qubes OS for network and USB controller qubes; guest cannot add new PCI devices, but controls config writes (`PCI_COMMAND`) and DMA on its assigned device(s).
  - ACPI S3/S5 sleep: dom0-controlled; guest cannot initiate host sleep.

- **Ratings:**
  - `defect: high` — `amd_iommu_suspend()` unconditionally disables AMD IOMMU DMA translation and interrupt remapping during suspend/shutdown, directly violating the `force_iommu` security guarantee that Intel VT-d (`vtd_suspend()`, commit `3890bbbfc3d4`) explicitly enforces.
  - `trigger under Qubes defaults: medium` — requires an AMD host and a routine dom0 S3 suspend or S5 shutdown (cannot be initiated by the attacker alone), plus a compromised driver domain (`sys-net`/`sys-usb`) whose assigned PCIe device issues DMA during the suspend window (`PCI_COMMAND_MASTER` stays set by default on S5 and can be kept set on S3 via `xen-pciback` `command_write()`).

---

## LEAD X44-0155-02 | xen/drivers/passthrough/amd/iommu_init.c:1607 | amd_iommu_resume deadlocks recursively on iommu->lock via enable_iommu -> set_x2apic_affinity on AMD x2APIC systems

- **Path from attacker to the line:**
  - Dom0 initiates ACPI S3 suspend and the host resumes from S3 (or `lapic_suspend()` fails during suspend and rolls back via `device_power_up(SAVED_IOMMU)`):
    1. `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:254, 502`, dom0 `XSM_PRIV`) -> `acpi_enter_sleep()` -> `enter_state()` (`xen/arch/x86/acpi/power.c:172`).
    2. On wakeup (with IRQs disabled, APs offline, `cpu_online_map` containing CPU 0), `enter_state()` calls `device_power_up(SAVED_ALL)` (`power.c:254`, or `device_power_up(error)` at `219`).
    3. `device_power_up()` (`power.c:121`) calls `iommu_resume()` (`xen/drivers/passthrough/iommu.c:625`) -> `amd_iommu_resume()` (`xen/drivers/passthrough/amd/iommu_init.c:1595`).
    4. `amd_iommu_resume()` calls `disable_iommu(iommu)` (`1606`) and `enable_iommu(iommu)` (`1607`).
    5. `enable_iommu()` (`854-918`) acquires `spin_lock_irqsave(&iommu->lock, flags)` at `858`, enters `if ( iommu->msi.irq > 0 )` (`876`, true after boot's `amd_iommu_init_late()`), acquires `spin_lock(&desc->lock)` at `880`, enters `if ( iommu->ctrl.int_cap_xt_en )` (`882`), and calls `set_x2apic_affinity(desc, NULL)` at `884`.
    6. `set_x2apic_affinity()` (`487-513`) calls `set_desc_affinity(desc, NULL)` (`491`, which assigns a vector on `TARGET_CPUS` = `&cpu_online_map` and returns CPU 0's APIC ID != `BAD_APICID`) and then calls `spin_lock_irqsave(&iommu->lock, flags)` at `509` on the same `spinlock_t iommu->lock` already held at `858`.

- **What the attacker controls and what goes wrong:**
  - No untrusted guest input is required (dom0-only S3 resume path).
  - Quoted code (`xen/drivers/passthrough/amd/iommu_init.c:1595-1610`, `858-886`, `487-513`):
    ```c
    void cf_check amd_iommu_resume(void)
    {
        struct amd_iommu *iommu;
        bool invalidate_all = true;

        for_each_amd_iommu ( iommu )
        {
            disable_iommu(iommu);
            enable_iommu(iommu);
            if ( !iommu->features.flds.ia_sup )
                invalidate_all = false;
        }
    ```
    In `enable_iommu()` (`858, 876-886`):
    ```c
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
    ```
    In `set_x2apic_affinity()` (`487-513`):
    ```c
    static void cf_check set_x2apic_affinity(
        struct irq_desc *desc, const cpumask_t *mask)
    {
        struct amd_iommu *iommu = desc->action->dev_id;
        unsigned int dest = set_desc_affinity(desc, mask);
        ...
        if ( dest == BAD_APICID )
            return;
        ...
        spin_lock_irqsave(&iommu->lock, flags);
        writeq(ctrl.raw, iommu->mmio_base + IOMMU_XT_INT_CTRL_MMIO_OFFSET);
        writeq(ctrl.raw, iommu->mmio_base + IOMMU_XT_PPR_INT_CTRL_MMIO_OFFSET);
        spin_unlock_irqrestore(&iommu->lock, flags);
    }
    ```
  - Consequences:
    - `[shown]` `struct amd_iommu`'s `lock` (`iommu.h:78`) is a plain non-recursive `spinlock_t`. At boot, `amd_iommu_init_one(iommu, false)` ran `enable_iommu()` while `iommu->msi.irq == 0`, skipping lines `876-894`, and `amd_iommu_init_late()` later set `iommu->msi.irq` and called `set_x2apic_affinity()` without holding `iommu->lock`. On S3 resume (`amd_iommu_resume()`, the only other caller of `enable_iommu()`), `iommu->msi.irq > 0` and `iommu->ctrl.int_cap_xt_en == 1`, so `set_x2apic_affinity()` attempts to acquire `iommu->lock` recursively on CPU 0.
    - `[shown]` `spin_debug_disable()` (`power.c:213`) only disables lock-debug checks (no-op in Qubes release builds, `xen/include/xen/spinlock.h:38`); the underlying ticket spinlock spins forever with interrupts disabled, deterministically hanging the host on every S3 resume on AMD x2APIC systems.
    - `[shown]` `enable_iommu()` (`858` -> `880`) also acquires `iommu->lock` then `desc->lock`, inverting the `desc->lock` -> `iommu->lock` locking order used by `iov_adjust_irq_affinities()` (`812` -> `509`) and `amd_iommu_init_late()` (`1524` -> `509`).
    - `[shown]` Independently at `amd_iommu_resume()` line `1606`, `disable_iommu(iommu)` exits immediately at `if ( unlikely(!iommu->enabled) ) goto out;` (`926`) because `amd_iommu_suspend()` already cleared `iommu->enabled = 0`. Thus `disable_iommu()` does not actually disable hardware MMIO registers if BIOS/firmware left IOMMU registers enabled during S3 resume, contrary to its comment at `1602-1605`.

- **Preconditions under Qubes defaults (and unknowns):**
  - AMD platform with x2APIC and AMD IOMMU GA+XT support (`iommu->ctrl.int_cap_xt_en == 1`), which is enabled by default on modern AMD CPUs (Zen 2+) under Qubes OS (`opt_x2apic = true` in `apic.c:82`, not overridden by `qubes-anaconda/qubesos.conf:56`).
  - Dom0 initiates ACPI S3 suspend/resume (`XENPF_enter_acpi_sleep`, `XSM_PRIV`). No untrusted domain can trigger host S3 suspend.
  - Unknowns: whether any AMD platform BIOS fails `iov_supports_xt()` (leaving `int_cap_xt_en == 0`, which avoids this deadlock and instead hits `X44-0155-03`).

- **Decisive observation for a lab test:**
  - On an AMD host (or nested KVM/QEMU AMD-Vi guest with x2APIC/XT enabled) booted under Xen with `x2apic=on` (default), verify `iommu->ctrl.int_cap_xt_en == 1` at boot and trigger ACPI S3 suspend/resume from dom0. Observe CPU 0 hanging unconditionally inside `amd_iommu_resume()` -> `enable_iommu()` -> `set_x2apic_affinity()` at the recursive `spin_lock_irqsave(&iommu->lock, flags)` (in a debug build or NMI backtrace, `set_x2apic_affinity` -> `_spin_lock_irqsave` directly beneath `enable_iommu`).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable): `git log -L :enable_iommu:xen/drivers/passthrough/amd/iommu_init.c` and `git log -L :set_x2apic_affinity:xen/drivers/passthrough/amd/iommu_init.c` confirm this deadlock was introduced in commit `d9e49d1afe` (`AMD/IOMMU: adjust setup of internal interrupt for x2APIC mode`) and has NOT been fixed.
  - `xsa-history.tsv`: none of `XSA-36`, `XSA-373`, `XSA-378`, `XSA-442`, `XSA-524` touch this deadlock.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing report mentions `amd_iommu_resume` or `set_x2apic_affinity` deadlock (only `XEN-WAVE-SETUP-20261219` tables and raw diff/index lists).

- **Comparison with r43 (Xen 4.19.6):**
  - Identical deadlock present in `r43` (`iommu_init.c:1617-1640`, `enable_iommu` at `869-935`, `set_x2apic_affinity` at `501-527`).

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_init.c:amd_iommu_resume -k 10`:
    - `vtd_resume` (`xen/drivers/passthrough/vtd/iommu.c:3016-3053`): checked; writes `DMAR_FEDATA_REG`/`DMAR_FEADDR_REG`/`DMAR_FEUADDR_REG` directly under `iommu->register_lock` without calling any affinity helper that re-acquires `register_lock`. No equivalent deadlock.
    - `amd_iommu_init_late` (`iommu_init.c:1502-1539`): checked; calls `set_x2apic_affinity` while holding only `desc->lock`, NOT `iommu->lock`. No deadlock.
    - `iov_adjust_irq_affinities` (`iommu_init.c:803-819`): checked; acquires `desc->lock` only, then calls `set_x2apic_affinity` (acquires `iommu->lock`). No deadlock.
  - `xenidx.py query --tree r44 "re-enable IOMMU on resume reset command buffer tail and log head pointers" -k 10`: checked `enable_iommu`, `iommu_reset_log`, `vtd_resume`, `amd_iommu_init_one`; deadlock is specific to `amd_iommu_resume` -> `enable_iommu` -> `set_x2apic_affinity`.

- **Optional features / parameters and Qubes defaults:**
  - `x2apic` (`opt_x2apic`): defaults to `true` (`xen/arch/x86/apic.c:82`); `qubes-anaconda/qubesos.conf:56` does not pass `x2apic=0`; guest cannot change it.
  - `iommu_intremap`: defaults to enabled (`iommu_intremap_full`, downgraded to `restricted` if `!has_xt` at `iommu_init.c:1441`); guest cannot change it.
  - AMD IOMMU GA/XT hardware capability (`features.flds.ga_sup && features.flds.xt_sup`): present on modern AMD Zen 2+ hardware; guest cannot change it.

- **Ratings:**
  - `defect: high` — 100% deterministic recursive spinlock self-deadlock on S3 resume on AMD x2APIC systems, proven directly from quoted source lines (`1607` -> `858` -> `884` -> `509`), unfixed in r43, r44, and 4.23-unstable.
  - `trigger under Qubes defaults: low` — under the threat model (attacker in qube, stub domain, or driver domain), an untrusted domain cannot initiate host S3 suspend (`XENPF_enter_acpi_sleep` requires dom0 `XSM_PRIV`); however, any user performing S3 suspend/resume on a default AMD x2APIC Qubes OS installation hits this host hang unconditionally.

---

## LEAD X44-0155-03 | xen/drivers/passthrough/amd/iommu_init.c:1607 | amd_iommu_resume fails to reset software cmd_buffer.tail and event/ppr_log.head when hardware pointers reset to 0

- **Path from attacker to the line:**
  - Pre-suspend (untrusted domain influence):
    1. Normal or malicious activity in any HVM/PVH qube or driver domain (`sys-net`/`sys-usb`) causes Xen IOMMU operations (`iommu_map`/`iommu_unmap`/grant map/unmap/device flush -> `send_iommu_command()` at `xen/drivers/passthrough/amd/iommu_cmd.c:26-55`), advancing software `iommu->cmd_buffer.tail` (mod `iommu->cmd_buffer.size`).
    2. Any DMA or interrupt fault from a driver domain's passed-through PCI device causes `iommu_interrupt_handler()` (`iommu_init.c:713`) -> `do_amd_iommu_irq()` -> `iommu_read_log()` (`311-349`), advancing software `iommu->event_log.head` (and similarly `iommu->ppr_log.head` if PPR is used).
  - S3 resume (dom0-initiated):
    3. `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:254, 502`) -> `enter_state()` -> `device_power_up()` (`xen/arch/x86/acpi/power.c:121`) -> `iommu_resume()` -> `amd_iommu_resume()` (`xen/drivers/passthrough/amd/iommu_init.c:1595, 1607`).
    4. `amd_iommu_resume()` calls `enable_iommu(iommu)` (`854-918`), which calls `set_iommu_command_buffer_control(iommu, IOMMU_CONTROL_ENABLED)` (`897` -> `197-210`), `set_iommu_event_log_control(iommu, IOMMU_CONTROL_ENABLED)` (`901` -> `250-265`), and (if `ppr_sup`) `set_iommu_ppr_log_control(iommu, IOMMU_CONTROL_ENABLED)` (`904` -> `267-285`).
    5. `enable_iommu()` (`917`, when `ia_sup`) calls `amd_iommu_flush_all_caches(iommu)` -> `invalidate_iommu_all()` -> `send_iommu_command()` (`iommu_cmd.c:26-55`); when `!ia_sup`, `amd_iommu_resume()` (`1615-1616`) calls `invalidate_all_devices()` and `invalidate_all_domain_pages()` -> `send_iommu_command()`.
  - Post-resume (driver domain fault):
    6. A passed-through device in a compromised driver domain triggers an IOMMU fault -> `iommu_interrupt_handler()` (`713`) -> `do_amd_iommu_irq()` (`688`) -> `iommu_check_event_log()` -> `iommu_read_log()` (`288-355`).

- **What the attacker controls and what goes wrong:**
  - Quoted code (`xen/drivers/passthrough/amd/iommu_init.c:197-210`, `250-285`, `311-349`; `xen/drivers/passthrough/amd/iommu_cmd.c:34-52`):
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
    Similarly `set_iommu_event_log_control()` (`254-258`) and `set_iommu_ppr_log_control()` (`271-275`) write `0` to hardware `EVENT_LOG_HEAD/TAIL` and `PPR_LOG_HEAD/TAIL`, without resetting `iommu->event_log.head` or `iommu->ppr_log.head` (whereas `iommu_reset_log()` at line `393` explicitly does `log->head = 0;` before calling `ctrl_func(iommu, IOMMU_CONTROL_ENABLED)`).
    In `send_iommu_command()` (`xen/drivers/passthrough/amd/iommu_cmd.c:34-52`):
    ```c
        tail = iommu->cmd_buffer.tail + sizeof(cmd_entry_t);
        if ( tail == iommu->cmd_buffer.size )
            tail = 0;

        while ( tail == (readl(iommu->mmio_base +
                               IOMMU_CMD_BUFFER_HEAD_OFFSET) &
                         IOMMU_RING_BUFFER_PTR_MASK) )
        {
            printk_once(XENLOG_ERR "AMD IOMMU %pp: no cmd slot available\n",
                        &iommu->sbdf);
            cpu_relax();
        }

        memcpy(iommu->cmd_buffer.buffer + iommu->cmd_buffer.tail,
               cmd, sizeof(cmd_entry_t));

        iommu->cmd_buffer.tail = tail;

        writel(tail, iommu->mmio_base + IOMMU_CMD_BUFFER_TAIL_OFFSET);
    ```
    In `iommu_read_log()` (`xen/drivers/passthrough/amd/iommu_init.c:309-348`):
    ```c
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
  - Consequences:
    - `[shown]` When `iommu->cmd_buffer.tail == iommu->cmd_buffer.size - sizeof(cmd_entry_t)` prior to S3 suspend, `send_iommu_command()` on S3 resume computes `tail = 0`, observes hardware `IOMMU_CMD_BUFFER_HEAD == 0` (while hardware `TAIL == 0`, so hardware has no pending commands to process and will never advance `HEAD`), and spins infinitely in `while ( tail == ... ) cpu_relax();` with interrupts disabled, hanging the host on S3 resume.
    - `[shown]` When `0 < iommu->cmd_buffer.tail < iommu->cmd_buffer.size - sizeof(cmd_entry_t)` prior to S3 suspend, `send_iommu_command()` writes the new command at offset `cmd_buffer.tail` and writes hardware `TAIL = cmd_buffer.tail + 16` while hardware `HEAD == 0`, causing the AMD IOMMU to re-execute all stale commands remaining in ring slots `[0 .. cmd_buffer.tail)` (including stale `COMPLETION_WAIT` stores to per-CPU `poll_slot` addresses and stale invalidations).
    - `[shown]` When `iommu->event_log.head != 0` (or `ppr_log.head != 0`) prior to S3 suspend, after S3 resume hardware writes new fault entries starting at slot `0` (`HW TAIL = 16`) while `iommu_read_log()` reads `log->buffer + log->head` (whose `code` field was cleared to `0` at line `341`). Each fault interrupt hits the `IOMMU_LOG_ENTRY_TIMEOUT` (`1000` x `udelay(1)` = 1 ms) busy-wait loop in `do_amd_iommu_irq` softirq tasklet without consuming slot `0` or updating hardware `EVENT_LOG_HEAD`, suppressing fault logging until hardware `TAIL` catches up to stale `log->head` or triggers overflow reset (`iommu_reset_log()`).
    - `[inferred]` A compromised driver domain (`sys-net`/`sys-usb`) can induce IOMMU faults before and after S3 suspend/resume to cause repeated 1 ms softirq busy-wait stalls and mask its post-resume DMA fault logs until overflow, or generate IOMMU commands before suspend that can land `cmd_buffer.tail` on `size - 16` (1-in-N slots, e.g. 1 in 256 for a 4 KB ring) to hang the host on S3 resume.

- **Preconditions under Qubes defaults (and unknowns):**
  - AMD platform with AMD-Vi enabled, dom0 performs ACPI S3 suspend/resume (`XENPF_enter_acpi_sleep`, `XSM_PRIV`).
  - Reached during S3 resume only when `iommu->ctrl.int_cap_xt_en == 0` (systems booted with `x2apic=0` or older AMD platforms lacking `ga_sup`/`xt_sup`), or after `X44-0155-02` is fixed — because when `int_cap_xt_en == 1` (default on Zen 2+), `enable_iommu()` deadlocks earlier at line `884` before reaching `set_iommu_command_buffer_control()` at line `897`.
  - Unknowns: whether a guest can deterministically predict the exact value of `iommu->cmd_buffer.tail` modulo `cmd_buffer.size` without timing/side-channel feedback (command buffer is shared across dom0 and all domains behind that IOMMU).

- **Decisive observation for a lab test:**
  - On an AMD host (or nested KVM/QEMU AMD-Vi guest) booted with `x2apic=0` (or with `X44-0155-02` patched):
    1. Advance `iommu->cmd_buffer.tail` to `iommu->cmd_buffer.size - 16` via IOMMU flushes, then perform dom0 S3 suspend/resume; observe `AMD IOMMU ...: no cmd slot available` and an indefinite hang inside `amd_iommu_resume()` -> `enable_iommu()` -> `amd_iommu_flush_all_caches()` -> `send_iommu_command()`.
    2. Trigger at least one IOMMU event before S3 suspend (so `iommu->event_log.head != 0`), resume from S3, and trigger a DMA fault from a passed-through device; observe `iommu_read_log()` logging `AMD-Vi: No entry written to Event Log` (in debug builds) and spending 1 ms per fault without reporting the fault at slot 0 until overflow.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable): `git log -L :set_iommu_command_buffer_control:xen/drivers/passthrough/amd/iommu_init.c`, `git log -L :set_iommu_event_log_control:xen/drivers/passthrough/amd/iommu_init.c`, and `git show HEAD:xen/drivers/passthrough/amd/iommu_init.c` confirm none of `cmd_buffer.tail`, `event_log.head`, or `ppr_log.head` are reset on resume.
  - `xsa-history.tsv`: `XSA-373` (`df242851ddc9`) resized `cmd_buffer` dynamically to prevent ring-full hangs but did not reset `cmd_buffer.tail` on S3 resume.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing report mentions `cmd_buffer.tail`, `event_log.head`, or `amd_iommu_resume` ring-buffer desync.

- **Comparison with r43 (Xen 4.19.6):**
  - Identical code in `r43` (`iommu_init.c:210-298`, `869-935`, `1617-1640`).

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_init.c:amd_iommu_resume -k 10` and `xenidx.py query --tree r44 "re-enable IOMMU on resume reset command buffer tail and log head pointers" -k 10`:
    - `iommu_reset_log` (`iommu_init.c:358-396`): checked; explicitly sets `log->head = 0;` at line `393` before calling `ctrl_func(iommu, IOMMU_CONTROL_ENABLED)`, confirming the missing reset in `enable_iommu()` / `amd_iommu_resume()`.
    - Intel VT-d `vtd_resume` (`vtd/iommu.c:3016-3053`) -> `enable_qinval` (`vtd/qinval.c:490-564`): checked; `qinval_next_index()` (`qinval.c:53`) reads hardware `DMAR_IQT_REG` directly rather than maintaining a separate software shadow tail, so VT-d is not affected by this bug class.

- **Optional features / parameters and Qubes defaults:**
  - `x2apic` (`opt_x2apic`): defaults to `true` (`apic.c:82`); `qubes-anaconda/qubesos.conf:56` leaves it default. Thus on modern AMD Zen 2+ systems, `X44-0155-02` fires first unless `x2apic=0` is configured on Xen cmdline (or `X44-0155-02` is fixed) or the AMD platform lacks GA+XT. Guest cannot change it.
  - `iommu_enable`: defaults to `1` (`iommu.c:32`); guest cannot change it.
  - ACPI S3 sleep: dom0-controlled; guest cannot initiate it.

- **Ratings:**
  - `defect: high` — clear software/hardware ring-buffer state desynchronization on every AMD IOMMU S3 resume (guaranteed hang when `cmd_buffer.tail == size - 16`, stale command replay otherwise, and broken event/PPR log consumption with 1 ms softirq busy-wait stalls).
  - `trigger under Qubes defaults: low` — requires dom0 S3 suspend/resume plus either `x2apic=0` / non-XT AMD hardware (otherwise `X44-0155-02` hangs first), and exact `cmd_buffer.tail` alignment (`size - 16`) is probabilistic for an unprivileged guest, while post-resume `event_log.head` stalls are easily triggered by a driver domain once resumed.
