# Findings: X44-0166 (`xen/drivers/passthrough/vtd/iommu.c:2951-3297`)

## LEAD X44-0166-01 | xen/drivers/passthrough/vtd/iommu.c:2979 | vtd_suspend disables VT-d DMA translation before S3/S5 when force_iommu is false

- **Consequences:**
  - `shown`: When `force_iommu` is false, `vtd_suspend()` clears `DMA_GCMD_TE` via `iommu_disable_translation(iommu)` on every DRHD before ACPI S3/S5 entry (`lapic_suspend()`, `wbinvd`, `do_suspend_lowlevel()` / `acpi_enter_sleep_state()`).
  - `inferred`: Any passed-through PCI device owned by a compromised driver domain (`sys-net`/`sys-usb`) that remains bus-master active during Qubes S3 suspend can issue un-remapped physical DMA to host RAM (Xen hypervisor, S3 wakeup code, or dom0 memory) during that pre-sleep window.
  - `shown`: When `!force_iommu && iommu_intremap && !iommu_x2apic_enabled`, line `2988` skips `disable_qinval(iommu)` expecting `lapic_suspend()` to disable it, but `lapic_suspend()` (`apic.c:626`) only calls `iommu_disable_x2apic()` if `iommu_x2apic_enabled` is true.

- **Path from attacker to line:**
  - Attacker controls a driver domain (`sys-net`/`sys-usb`) with a passed-through PCI device.
  - On user-initiated S3 suspend, dom0 runs `52qubes-pause-vms` -> `internal.SuspendPre` (`qubes/api/internal.py:299`) -> `vm.suspend()` (`qubes/vm/qubesvm.py:2142-2177`), invoking `qubes.SuspendPre` inside the untrusted driver domain (ignored or timed out logs `"suspending anyway"`) and pausing vCPUs via `pMSuspendForDuration` without detaching or clearing Bus Master Enable on PCI devices.
  - Dom0 invokes `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:501`) -> `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:330`) -> `enter_state()` (`power.c:172`, calls `freeze_domains()` which only pauses vCPUs) -> `device_power_down()` (`power.c:103`) -> `iommu_suspend()` (`xen/drivers/passthrough/iommu.c:617`) -> `vtd_suspend()` (`xen/drivers/passthrough/vtd/iommu.c:2952`, line `2979-2982`).

- **Attacker control and defect:**
  - The driver domain controls its passed-through PCI device's DMA state and receives `qubes.SuspendPre` right before host S3 entry. Because `vtd_suspend()` only preserves VT-d DMA translation when `force_iommu` is set, DMA remapping is turned off before power-down whenever `force_iommu == false`:
  ```c
  // xen/drivers/passthrough/vtd/iommu.c:2978-2989
          /* don't disable VT-d engine when force_iommu is set. */
          if ( force_iommu )
              continue;

          iommu_disable_translation(iommu);

          /* If interrupt remapping is enabled, queued invalidation
           * will be disabled following interupt remapping disabling
           * in local apic suspend
           */
          if ( !iommu_intremap && iommu_qinval )
              disable_qinval(iommu);
  ```

- **Preconditions under Qubes defaults:**
  - Intel VT-d host with an untrusted driver domain (`sys-net`/`sys-usb`) holding a passed-through PCI device, dom0 performing ACPI S3 suspend (or S5 via `XENPF_enter_acpi_sleep`), AND `force_iommu == false` (`iommu_x2apic_enabled == false`, e.g. firmware sets `ACPI_DMAR_X2APIC_OPT_OUT`, `x2apic=0`, or no x2APIC/EIM).
  - Could not establish from source alone what fraction of deployed Qubes Intel laptops have `ACPI_DMAR_X2APIC_OPT_OUT` set in firmware DMAR tables, or exact bus-master quiescing performed by dom0 `pciback`/ACPI on specific hardware platforms.

- **Decisive lab observation:**
  - On an Intel Xen system booted with default Qubes Xen options plus `x2apic=0` (or a DMAR table with `ACPI_DMAR_X2APIC_OPT_OUT`) so `force_iommu == 0` while `iommu_enabled == 1`, inspect `DMAR_GSTS_REG` (`DMA_GSTS_TES` bit) immediately after `vtd_suspend()` runs during S3 suspend entry: observe `DMA_GSTS_TES` transitioning from `1` to `0` prior to `do_suspend_lowlevel()`, confirming VT-d DMA translation is disabled while a passed-through PCI device remains attached to a paused driver domain.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `vtd_suspend()` is unchanged since commit `991a06d71a` (and the `force_iommu` gate dates back to `3890bbbfc3`, 2009); not fixed.
  - `xsa-history.tsv`: no XSA for `vtd_suspend`.
  - Tracker grep (`/srv/qubes-lab/tracker`, `docs/submissions.md`, `advisories/`): no matches for `vtd_suspend` or `amd_iommu_suspend`.

- **Comparison with `r43`:**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/drivers/passthrough/vtd/iommu.c:2980-3021` (zero diff against `r44`).

- **Variants (`xenidx.py similar` and `query`):**
  - `xen/drivers/passthrough/amd/iommu_init.c:1580` (`amd_iommu_suspend`): **stronger variant** — unconditionally calls `amd_iommu_crash_shutdown()` -> `disable_iommu(iommu)` on every AMD IOMMU during S3/S5 suspend without even checking `force_iommu`, affecting AMD Qubes hosts unconditionally on S3 suspend.
  - `xen/drivers/passthrough/vtd/iommu.c:2995` (`vtd_crash_shutdown`): gated by `iommu_crash_disable` (always false; `CONFIG_KEXEC` is unset).
  - `xen/drivers/passthrough/vtd/iommu.c:3233` (`vtd_quiesce`) and `xen/drivers/passthrough/amd/iommu_init.c:1620` (`amd_iommu_quiesce`): clean (mask fault interrupts only; keep translation enabled).

- **Optional features / parameters and Qubes defaults:**
  - `force_iommu` (`iommu=force` / `iommu=required`): defaults to `false` (`xen/drivers/passthrough/iommu.c:34`). Qubes `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`) omits it. Automatically set to `1` in `xen/arch/x86/apic.c:844-845` only if `iommu_x2apic_enabled` is true. Guest cannot change it.
  - `x2apic` (`opt_x2apic`): defaults to `true` (`xen/arch/x86/apic.c:82`), disabled if firmware sets `ACPI_DMAR_X2APIC_OPT_OUT` (`xen/drivers/passthrough/vtd/dmar.c:1148-1152`) or admin passes `x2apic=0`. Guest cannot change it.
  - ACPI S3 suspend: standard Qubes dom0 power management (`qubes-core-admin-linux/pm-utils/52qubes-pause-vms`, `qubes-core-admin/qubes/vm/qubesvm.py:2142`); guest cannot initiate host S3 directly (must wait for user/dom0).

- **Ratings:**
  - `defect: medium` — Violates the IOMMU DMA-isolation invariant during suspend whenever `force_iommu` is false (and unconditionally in the AMD variant), contrary to Xen's own security rationale in commit `3890bbbfc3`.
  - `trigger under Qubes defaults: low` — Requires both user/dom0 S3 suspend AND a platform where `iommu_x2apic_enabled` is false (e.g., `ACPI_DMAR_X2APIC_OPT_OUT` or `x2apic=0`) on Intel; on AMD (`amd_iommu_suspend` variant), no x2APIC opt-out precondition is needed.

---

## LEAD X44-0166-02 | xen/drivers/passthrough/vtd/iommu.c:3173 | intel_iommu_quarantine_init zeroes host physical MFN 0 on second call for RMRR devices under basic quarantine

- **Consequences:**
  - `shown`: Under `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`scratch_page == false`), `pdev->arch.leaf_mfn` remains `0` while `pdev->arch.vtd.pgd_maddr` is retained for any PCI device matching an ACPI RMRR entry (`rmrr_found == true`). On the second call to `intel_iommu_quarantine_init()`, `if ( pdev->arch.vtd.pgd_maddr )` triggers `clear_domain_page(pdev->arch.leaf_mfn)` -> `clear_domain_page(_mfn(0))`, zeroing host physical page `0x00000000..0x00000fff` (BIOS IVT / real-mode low memory).
  - `inferred`: Destroying low physical memory page 0 can break firmware real-mode callbacks and ACPI S3 resume on BIOS/legacy paths, and a compromised driver domain assigned an RMRR device (such as a laptop USB controller) can trigger it on demand by crashing or shutting itself down.

- **Path from attacker to line:**
  - First call occurs when dom0 assigns the RMRR PCI device from `hardware_domain` to a driver domain (`XEN_DOMCTL_assign_device` -> `assign_device` `xen/drivers/passthrough/pci.c:1626` -> `iommu_quarantine_dev_init` `xen/drivers/passthrough/iommu.c:539` -> `intel_iommu_quarantine_init` `xen/drivers/passthrough/vtd/iommu.c:3154`), leaving `pdev->arch.vtd.pgd_maddr != 0` and `pdev->arch.leaf_mfn == _mfn(0)`.
  - Second call can be triggered by the untrusted driver domain exiting or crashing itself (`SCHEDOP_shutdown`) -> domain teardown -> `pci_release_devices()` (`xen/drivers/passthrough/pci.c:961,988`) -> `deassign_device()` (`pci.c:913`) -> `iommu_quarantine_dev_init()` (`iommu.c:539`) -> `intel_iommu_quarantine_init()` (`vtd/iommu.c:3171-3174`), or by dom0 detaching/restarting the qube.

- **Attacker control and defect:**
  - `arch_pci_init_pdev()` (`xen/drivers/passthrough/x86/iommu.c:532-535`) leaves `pdev->arch.leaf_mfn` at zero (`_mfn(0)`). When `scratch_page` is false and an RMRR exists, lines `3213-3223` are skipped and line `3227` does not call `quarantine_teardown()`, so `pdev->arch.vtd.pgd_maddr` stays non-zero. On re-entry, line `3173` clears `leaf_mfn` without checking `scratch_page` or validity:
  ```c
  // xen/drivers/passthrough/vtd/iommu.c:3171-3175, 3211-3228
      if ( pdev->arch.vtd.pgd_maddr )
      {
          clear_domain_page(pdev->arch.leaf_mfn);
          return 0;
      }
      ...
      pdev->arch.vtd.pgd_maddr = page_to_maddr(pg);

      if ( !rc && scratch_page )
      {
          ...
          pdev->arch.leaf_mfn = page_to_mfn(pgs[0]);
      }

      page_list_move(&pdev->arch.pgtables_list, &hd->arch.pgtables.list);

      if ( rc || (!scratch_page && !rmrr_found) )
          quarantine_teardown(pdev, drhd);
  ```

- **Preconditions under Qubes defaults:**
  - Intel VT-d host running default `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`scratch_page == false`), with a passed-through PCI device covered by an ACPI RMRR entry (common on Intel USB controllers) assigned to a driver domain (`sys-usb`/`sys-net`) that is stopped, crashed, or restarted.
  - Could not establish whether UEFI-only platforms without legacy BIOS IVT usage suffer an immediate host crash upon MFN 0 zeroing (depends on platform firmware/S3 path).

- **Decisive lab observation:**
  - Under default `CONFIG_IOMMU_QUARANTINE_BASIC=y` with an RMRR-associated PCI device, compare host physical page `0x00000000..0x00000fff` before and after a second quarantine transition (e.g., assign to driver domain then destroy/deassign): observe MFN 0 overwritten with all zeroes immediately after the second `intel_iommu_quarantine_init()` call.

- **Duplicate search:**
  - **Duplicate of prior internal finding `EXP-U39-06` (C7)**: already documented and proven in `/srv/qubes-lab/tracker/work/EXP-U39/finding-06/report.md` and `/srv/qubes-lab/tracker/work/FINDINGS-EXP-U39-A2/docs.patch` (not yet listed in `docs/submissions.md`).
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still unfixed; last commit touching `intel_iommu_quarantine_init` was XSA-445 (`3af0a4f9228c`).
  - `xsa-history.tsv`: XSA-302 (`319f9a0ba94c`) and XSA-445 (`3af0a4f9228c`) touched this function, neither fixed line `3173`.

- **Comparison with `r43`:**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/drivers/passthrough/vtd/iommu.c:3182-3259` (zero diff against `r44`).

- **Variants (`xenidx.py similar` and `query`):**
  - `xen/drivers/passthrough/amd/iommu_map.c:823` (`amd_iommu_quarantine_init`, line `842`): **exact same defect** for AMD IVMD devices (`if ( pdev->arch.amd.root_table ) { clear_domain_page(pdev->arch.leaf_mfn); return 0; }`), also covered by `EXP-U39-06`.
  - `xen/drivers/passthrough/vtd/iommu.c:2052` (`quarantine_teardown`) and `amd/iommu_map.c:882` (`amd_iommu_quarantine_teardown`): clean.

- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_IOMMU_QUARANTINE_BASIC=y` (in Qubes `xen/.config`; `CONFIG_IOMMU_QUARANTINE_SCRATCH_PAGE` unset) and `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`) does not pass `iommu=quarantine=scratch-page` -> `iommu_quarantine == IOMMU_quarantine_basic` (`scratch_page == false`). Guest cannot change it.
  - ACPI RMRR entry for a passed-through PCI device: firmware-supplied DMAR table; guest cannot add or modify RMRR entries.

- **Ratings:**
  - `defect: high` — Unconditionally zeroes host physical page MFN 0 (`clear_domain_page(_mfn(0))`) due to missing `scratch_page` / `INVALID_MFN` validation.
  - `trigger under Qubes defaults: high` — Default `CONFIG_IOMMU_QUARANTINE_BASIC=y` is active on all Qubes installations, and any driver domain with an RMRR PCI device triggers it on a normal restart or self-crash (note: already known internally as `EXP-U39-06`).
