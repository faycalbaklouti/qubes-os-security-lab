# Findings for X44-0312

All 29 functions in chunk `X44-0312` (`xen/drivers/vpci/rebar.c:1-176` and `xen/drivers/vpci/vpci.c:1-757`) remain class `D0` (dom0 only; `assign_virtual_sbdf` is `not-built`). No security leads reachable by an untrusted qube, stub domain, or driver domain were found under Qubes OS defaults.

Two clear memory-safety bugs reachable only by a PVH dom0 (both marked `code-note`, not security) were identified in `xen/drivers/vpci/vpci.c`:

## LEAD X44-0312-01 | xen/drivers/vpci/vpci.c:90 | vpci_deassign_device() leaves dangling v->vpci.pdev pointers before free_pdev() (code-note)

- **Category:** `code-note` (not security under Qubes OS threat model; requires PVH dom0 and privileged `PHYSDEVOP_pci_device_remove`).
- **Path:**
  1. PVH dom0 vCPU 0 writes `PCI_COMMAND` (toggling `PCI_COMMAND_MEMORY`) or an expansion ROM BAR via portio `0xcfc` (`xen/arch/x86/hvm/io.c:348` -> `vpci_write()` at `xen/drivers/vpci/vpci.c:596`) or ECAM MMCFG (`xen/arch/x86/hvm/io.c:481` -> `vpci_ecam_write()` at `vpci.c:705` -> `vpci_write()`).
  2. `vpci_write()` acquires `write_lock(&d->pci_lock)` and `spin_lock(&pdev->vpci->lock)`, calls `vpci_write_helper()` (`vpci.c:573`) -> `cmd_write()` (`xen/drivers/vpci/header.c:521`) -> `modify_bars()` (`header.c:308`) -> `defer_map()` (`header.c:287-306`), which stores `curr->vpci.pdev = pdev` (`header.c:297`) and raises `SCHEDULE_SOFTIRQ`. `vpci_write()` then releases `pdev->vpci->lock` and `d->pci_lock` (`vpci.c:676-677`).
  3. Before vCPU 0 finishes `vpci_process_pending()` (either before acquiring `read_lock(&v->domain->pci_lock)` at `header.c:186`, or after `rangeset_consume_ranges()` returns `-ERESTART` and drops `d->pci_lock` at `header.c:213`), PVH dom0 vCPU 1 calls `PHYSDEVOP_pci_device_remove` (`xen/drivers/pci/physdev.c:57-69`) -> `pci_remove_device()` (`xen/drivers/passthrough/pci.c:834-891`).
  4. `pci_remove_device()` acquires `pcidevs_lock()` (`pci.c:849`), acquires `write_lock(&pdev->domain->pci_lock)` (`pci.c:877`), calls `vpci_deassign_device(pdev)` (`pci.c:878` -> `vpci.c:90-124`), unlinks `pdev->domain_list`, drops `d->pci_lock` (`pci.c:880`), and calls `free_pdev(pseg, pdev)` (`pci.c:885` -> `xfree(pdev)` at `pci.c:466`).
  5. vCPU 0 resumes into `hvm_do_resume()` (`xen/arch/x86/hvm/hvm.c:527`) -> `vpci_process_pending(v)` (`header.c:177-194`), loading the dangling pointer `v->vpci.pdev` (`header.c:179`, before locking `d->pci_lock`) and dereferencing `pdev->vpci` and `pdev->domain` (`header.c:188`) after `xfree(pdev)`.
- **What goes wrong:**
  `vpci_deassign_device()` (`xen/drivers/vpci/vpci.c:90-124`) tears down `pdev->vpci` under `write_lock(&pdev->domain->pci_lock)` without clearing `v->vpci.pdev` across `pdev->domain`'s vCPUs (and `pci_remove_device()` does not pause the domain or drain pending vPCI BAR work before calling `free_pdev()` / `xfree(pdev)`):
  ```c
  // xen/drivers/vpci/vpci.c:90-124
  void vpci_deassign_device(struct pci_dev *pdev)
  {
      unsigned int i;

      ASSERT(rw_is_write_locked(&pdev->domain->pci_lock));

      if ( !has_vpci(pdev->domain) || !pdev->vpci )
          return;
      ...
      xfree(pdev->vpci);
      pdev->vpci = NULL;
  }
  ```
  ```c
  // xen/drivers/vpci/header.c:177-193
  bool vpci_process_pending(struct vcpu *v)
  {
      const struct pci_dev *pdev = v->vpci.pdev;
      ...
      if ( !pdev )
          return false;

      read_lock(&v->domain->pci_lock);

      if ( !pdev->vpci || (v->domain != pdev->domain) )
  ```
  When `pci_remove_device()` follows `vpci_deassign_device(pdev)` with `free_pdev(pseg, pdev)` -> `xfree(pdev)`, any vCPU with `v->vpci.pdev == pdev` holds a dangling pointer to freed Xen heap memory and dereferences `pdev->vpci` and `pdev->domain` at `header.c:188`. Note also that `vpci_process_pending()` reads `v->vpci.pdev` before taking `read_lock(&v->domain->pci_lock)`, so fixing the lifetime bug requires both clearing `v->vpci.pdev` on every vCPU under `write_lock(&pdev->domain->pci_lock)` in `vpci_deassign_device()` and re-reading `v->vpci.pdev` inside the `read_lock(&v->domain->pci_lock)` critical section in `vpci_process_pending()`. (As a secondary consequence of not clearing `v->vpci.pdev`, a `vpci_reset_device()` call between `defer_map()` and `vpci_process_pending()` reallocates `pdev->vpci` for the same domain, causing `header.c:188` to miss the reset and apply stale `v->vpci.cmd` state.)
- **Preconditions (and Qubes defaults):**
  - Requires a domain with `has_vpci(d)` enabled. On x86, `emulation_flags_ok()` (`xen/arch/x86/domain.c:753-811`) permits `X86_EMU_VPCI` only for PVH dom0 (`CAP_HVM | CAP_HWDOM`), and `CONFIG_HAS_VPCI_GUEST_SUPPORT` is unset in Qubes `r44` `xen/.config`.
  - Under Qubes OS defaults, dom0 is PV (`CONFIG_PV=y`, `opt_dom0_pvh = false` at `xen/arch/x86/dom0_build.c:268`), so `has_vpci(d)` is false for every domain on the system.
  - `PHYSDEVOP_pci_device_remove` requires `xsm_resource_unplug_pci(XSM_PRIV)` (`xen/drivers/passthrough/pci.c:840`), restricting removal to trusted dom0.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`): `vpci_deassign_device()` (`vpci.c:90-124`), `vpci_process_pending()` (`header.c:177-194`), and `pci_remove_device()` (`pci.c:875-886`) are unchanged and still have this UAF.
  - `r43` (`/srv/lanes/xenwave/trees/r43`): identical bug in `vpci.c:86-127`, `header.c:176-193`, and `pci.c`.
  - `xsa-history.tsv`: no XSAs for `xen/drivers/vpci/vpci.c`; `XSA-492` on `header.c` (`6bb83b1aa01b`) only split the XSM `iomem_mapping` hook and is unrelated.
  - Tracker (`/srv/qubes-lab/tracker`): not previously reported (grep for `vpci_deassign_device` and `vpci_process_pending` showed only unrelated MSI-X `msixtbl_list` and `vpci.h` stub notes).
- **Variants checked:**
  - `xenidx.py similar r44:xen/drivers/vpci/vpci.c:vpci_deassign_device` and query `"remove or deassign PCI device freeing vpci state while another vcpu accesses it"`: checked `pci_remove_device`, `deassign_device`, `pci_release_devices`, `free_pdev`, and `vpci_reset_device`. `deassign_device` and `pci_release_devices` do not free `pdev` (so `header.c:188` catches `!pdev->vpci` or domain mismatch unless reassigned to the same domain via `vpci_reset_device`). Only `pci_remove_device` calls `free_pdev()` -> `xfree(pdev)` on an active assigned `pdev`.
- **Ratings:**
  - `defect: high` -- Clear heap use-after-free of `struct pci_dev` in Xen ring 0 during concurrent deferred BAR mapping and PCI device removal.
  - `trigger under Qubes defaults: low` -- Unreachable under Qubes defaults (`code-note`, not security): Qubes runs PV dom0 (`has_vpci` is false for all domains), x86 forbids `X86_EMU_VPCI` for all domUs, and triggering removal requires privileged dom0 `PHYSDEVOP_pci_device_remove`.

## LEAD X44-0312-02 | xen/drivers/vpci/vpci.c:340 | vpci_remove_registers() races with vpci_deassign_device() freeing pdev->vpci via PHYSDEVOP_pci_mmcfg_reserved vs PHYSDEVOP_pci_device_reset (code-note)

- **Category:** `code-note` (not security under Qubes OS threat model; requires PVH dom0 and privileged `PHYSDEVOP_pci_device_reset` + `PHYSDEVOP_pci_mmcfg_reserved`).
- **Path:**
  1. PVH dom0 vCPU 0 calls `PHYSDEVOP_pci_device_reset` (`xen/drivers/pci/physdev.c:71-123`), passing `xsm_resource_setup_pci(XSM_PRIV, ...)` (`physdev.c:92`). It takes `pcidevs_lock()` (`physdev.c:96`), looks up `pdev`, takes `write_lock(&pdev->domain->pci_lock)` (`physdev.c:105`), **releases `pcidevs_lock()`** (`physdev.c:106`), and calls `vpci_reset_device(pdev)` (`physdev.c:113` -> `xen/include/xen/vpci.h:243`) -> `vpci_deassign_device(pdev)` (`vpci.c:90-124`), which calls `xfree(pdev->vpci); pdev->vpci = NULL;` (`vpci.c:122-123`).
  2. Concurrently, PVH dom0 vCPU 1 calls `PHYSDEVOP_pci_mmcfg_reserved` (`xen/arch/x86/physdev.c:527-559`), passing `xsm_resource_setup_misc(XSM_PRIV)` (`physdev.c:530`). When toggling MMCFG enable/disable state, `pci_mmcfg_reserved()` returns `0` (`xen/arch/x86/x86_64/mmconfig_64.c:136-180`), so line 542 calls `pci_segment_iterate(info.segment, physdev_check_pci_extcfg, &info)`.
  3. `pci_segment_iterate()` (`xen/drivers/passthrough/pci.c:1922-1942`) takes only `pcidevs_lock()` (`pci.c:1935`), which succeeds immediately because vCPU 0 released `pcidevs_lock()` at `drivers/pci/physdev.c:106`. It never acquires `pdev->domain->pci_lock`.
  4. `physdev_check_pci_extcfg()` (`xen/arch/x86/physdev.c:184`) calls `vpci_reinit_ext_capabilities(pdev)` (`xen/drivers/vpci/cap.c:392-411`), which reads `pdev->vpci` without `d->pci_lock` (`cap.c:394`) and passes it into `vpci_remove_registers(pdev->vpci, ...)` (`cap.c:404` -> `vpci.c:334-364`), `vpci_cleanup_capabilities(pdev, true)` (`cap.c:408` -> `rebar.c:53`), and `vpci_init_capabilities(pdev, true)` (`cap.c:410` -> `rebar.c:100`, `vpci.c:265`).
- **What goes wrong:**
  The two paths hold disjoint locks: `PHYSDEVOP_pci_device_reset` holds only `pdev->domain->pci_lock` while freeing `pdev->vpci` in `vpci_deassign_device()` (`vpci.c:122-123`), whereas `PHYSDEVOP_pci_mmcfg_reserved` holds only `pcidevs_lock()` while `vpci_reinit_ext_capabilities()` dereferences `pdev->vpci` inside `vpci_remove_registers()` (`vpci.c:340`), `cleanup_rebar()` (`rebar.c:56`), `init_rebar()` (`rebar.c:120`), and `vpci_add_register_mask()` (`vpci.c:302`):
  ```c
  // xen/drivers/vpci/vpci.c:334-341
  int vpci_remove_registers(struct vpci *vpci, unsigned int start,
                            unsigned int size)
  {
      struct vpci_register *rm, *tmp;
      unsigned int end = start + size;

      spin_lock(&vpci->lock);
  ```
  ```c
  // xen/drivers/vpci/vpci.c:122-123 (called from PHYSDEVOP_pci_device_reset after pcidevs_unlock())
      xfree(pdev->vpci);
      pdev->vpci = NULL;
  ```
  If vCPU 0 frees `pdev->vpci` after vCPU 1 passes the `if ( !pdev->vpci )` check at `cap.c:394`, vCPU 1 acquires `spin_lock(&vpci->lock)` and walks `vpci->handlers` on freed Xen heap memory (heap UAF) or dereferences a NULL `pdev->vpci` in `cleanup_rebar()` / `init_rebar()`. (Note: commit `d734babf8b` noted in `cap.c:397-400` that domain pausing was deferred for future DomU support, but even with PVH dom0 alone, omitting `write_lock(&pdev->domain->pci_lock)` in `vpci_reinit_ext_capabilities()` combined with early `pcidevs_unlock()` in `PHYSDEVOP_pci_device_reset` leaves `pdev->vpci` completely unsynchronized against concurrent deallocation.)
- **Preconditions (and Qubes defaults):**
  - Requires PVH dom0 (`has_vpci(hardware_domain) == true`, non-default: Qubes runs PV dom0 with `CONFIG_PV=y` and `opt_dom0_pvh = false`).
  - Both `PHYSDEVOP_pci_device_reset` (`xsm_resource_setup_pci(XSM_PRIV)`) and `PHYSDEVOP_pci_mmcfg_reserved` (`xsm_resource_setup_misc(XSM_PRIV)`) are restricted to trusted dom0.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`): `vpci_reinit_ext_capabilities()` (`cap.c:392-411`), `vpci_remove_registers()` (`vpci.c:334-364`), `vpci_deassign_device()` (`vpci.c:90-124`), and `PHYSDEVOP_pci_device_reset` (`drivers/pci/physdev.c:96-120`) are unchanged; still unfixed.
  - `r43` (`/srv/lanes/xenwave/trees/r43`): not present in `r43` (`vpci_reinit_ext_capabilities()` was introduced in 4.22 by commit `d734babf8b`).
  - `xsa-history.tsv`: no XSAs for `vpci.c`, `cap.c`, or `drivers/pci/physdev.c`.
  - Tracker (`/srv/qubes-lab/tracker`): not previously reported.
- **Variants checked:**
  - `xenidx.py similar r44:xen/drivers/vpci/vpci.c:vpci_remove_registers`: checked all other callers of `vpci_remove_registers()` (`vpci_capability_hide`, `cleanup_msi`, `cleanup_msix`, `cleanup_rebar`) and `vpci_add_register_mask()`; all other call paths originate from `vpci_assign_device()` / `vpci_deassign_device()` under `write_lock(&pdev->domain->pci_lock)`. Only `vpci_reinit_ext_capabilities()` invokes them without `d->pci_lock`.
- **Ratings:**
  - `defect: high` -- Clear heap use-after-free / NULL dereference of `pdev->vpci` in Xen ring 0 under concurrent dom0 `PHYSDEVOP_pci_device_reset` and `PHYSDEVOP_pci_mmcfg_reserved`.
  - `trigger under Qubes defaults: low` -- Unreachable under Qubes defaults (`code-note`, not security): Qubes runs PV dom0 (`has_vpci` is false for all domains), x86 forbids `X86_EMU_VPCI` for all domUs, and both hypercalls require `XSM_PRIV` (dom0 only).
