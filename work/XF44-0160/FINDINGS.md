# Findings — Chunk X44-0160 (`xen/drivers/passthrough/pci.c:1-1485`)

## LEAD X44-0160-01 | xen/drivers/passthrough/pci.c:541 | `pci_get_real_pdev()` returns NULL for valid phantom functions when higher function bit is cleared first, bypassing `pci_check_disable_device()` DMA fault throttling

- **Path:**
  1. Driver domain (`sys-net`, `sys-usb`, or any HVM qube with a passed-through PCIe device) programs its assigned PCIe device to issue faulting DMA transactions using a phantom function Requester ID.
  2. Host IOMMU hardware records a DMA translation fault with `source_id` / `device_id` set to the phantom function BDF and raises its fault interrupt:
     - Intel VT-d: `iommu_page_fault()` (`xen/drivers/passthrough/vtd/iommu.c:1112`) -> `vtd_fault_tasklet` -> `do_iommu_page_fault()` (`:1092`) -> `__do_iommu_page_fault()` (`:1023`, `:1075`) -> `pci_check_disable_device(iommu->drhd->segment, PCI_BUS(source_id), PCI_DEVFN(source_id))`.
     - AMD-Vi: `iommu_check_event_log()` (`xen/drivers/passthrough/amd/iommu_init.c:586`) -> `parse_event_log_entry()` (`:526`, `:578`) -> `pci_check_disable_device(iommu->sbdf.seg, PCI_BUS(bdf), PCI_DEVFN(bdf))`.
  3. `pci_check_disable_device()` (`xen/drivers/passthrough/pci.c:1181`) acquires `pcidevs_lock()` (`:1187`) and calls `pci_get_real_pdev(PCI_SBDF(seg, bus, devfn))` (`:1188`).
  4. `pci_get_real_pdev()` (`xen/drivers/passthrough/pci.c:529-546`) fails to resolve the real `pdev` at line 541 and returns `NULL`.

- **Attacker control and defect:**
  The attacker controls a passed-through PCIe device capable of phantom functions (`pdev->phantom_stride` set to `1` or `2` from `PCI_EXP_DEVCAP_PHANTOM` in `alloc_pdev()` at `pci.c:376-382` or via `pci-phantom=` at `:387-412`), and causes it to generate faulting DMA using a phantom function number whose lowest set bit above the real function number is greater than `phantom_stride`.

  Quoted code (`xen/drivers/passthrough/pci.c:529-546`):
  ```c
  struct pci_dev *pci_get_real_pdev(pci_sbdf_t sbdf)
  {
      struct pci_dev *pdev;
      int stride;

      for ( pdev = pci_get_pdev(NULL, sbdf), stride = 4;
            !pdev && stride; stride >>= 1 )
      {
          if ( !(sbdf.devfn & stride) )
              continue;
          sbdf.devfn &= ~stride;
          pdev = pci_get_pdev(NULL, sbdf);
          if ( pdev && stride != pdev->phantom_stride )
              pdev = NULL;
      }

      return pdev;
  }
  ```

  In-place mutation `sbdf.devfn &= ~stride` (`:539`) clears bit 2 (`stride = 4`) before bit 1 (`stride = 2`) and bit 0 (`stride = 1`), and line 541 rejects any found `pdev` unless `stride == pdev->phantom_stride`:
  - `real_fn = 0, phantom_stride = 2` (valid phantom functions `{2, 4, 6}`): querying `fn = 4` (`0b100`) clears bit 2 at `stride = 4`, reaching `fn = 0`, finds `pdev`, rejects it because `4 != 2`, sets `pdev = NULL`, and subsequent iterations see `sbdf.devfn == 0` so `!(sbdf.devfn & stride)` skips `stride = 2` and `stride = 1`, returning `NULL`.
  - `real_fn = 1, phantom_stride = 2` (valid phantom functions `{3, 5, 7}`): querying `fn = 5` (`0b101`) clears bit 2 at `stride = 4`, reaching `fn = 1`, rejects `pdev` because `4 != 2`, skips `stride = 2`, then clears bit 0 at `stride = 1` to look up `fn = 0`, returning `NULL`.
  - `real_fn = 0, phantom_stride = 1` (valid phantom functions `{1..7}`): querying `fn = 2`, `4`, or `6` clears bit 2 or bit 1 to reach `fn = 0` at `stride = 4` or `2`, rejects `pdev` because `stride != 1`, and skips `stride = 1` because bit 0 is clear, returning `NULL`.

  Consequences:
  - (`shown`) `pci_get_real_pdev()` returns `NULL` for 5 of the 17 valid `(real_fn, phantom_stride, phantom_fn)` combinations (`fn=4` for `0/stride 2`; `fn=5` for `1/stride 2`; `fn=2,4,6` for `0/stride 1`).
  - (`shown`) Inside `pci_check_disable_device()` (`pci.c:1188-1206`), `pdev == NULL` causes immediate return at line 1201, so `pdev->fault.count` is never incremented and `PCI_COMMAND_MASTER` is never cleared on the faulting device.
  - (`inferred`) A compromised driver domain owning a phantom-function-capable PCIe device (`phantom_stride` 1 or 2) can generate continuous IOMMU DMA fault interrupts and Xen `printk` log storms without Xen disabling Bus Mastering on the device (host CPU/log DoS).

- **Preconditions under Qubes defaults:**
  - Attacker has compromised a driver domain (e.g., `sys-net`, `sys-usb`, or another HVM qube with PCI passthrough) running with IOMMU enabled (Qubes default).
  - The passed-through PCIe device must have `pdev->phantom_stride` equal to `1` or `2` (either hardware `PCI_EXP_DEVCAP_PHANTOM` bits equal to `2` or `3` in `alloc_pdev()` `:376-382`, or host Xen boot parameter `pci-phantom=<sbdf>,1|2`) and must be able to emit DMA requests tagged with phantom function `2`, `4`, `5`, or `6`.
  - Could not establish how common `PCI_EXP_DEVCAP_PHANTOM` values `2`/`3` are on consumer NIC/USB/NVMe hardware used in Qubes driver domains (phantom functions are relatively rare on modern consumer PCIe devices).

- **Decisive observation for a lab test:**
  On a Xen host with a PCIe device (or emulated PCIe device in nested KVM/QEMU) exposing `PCI_EXP_DEVCAP_PHANTOM` = 2 (`phantom_stride = 2`) or booted with `pci-phantom=<sbdf>,2` (or `,1`) assigned to a domU, generate >= 10 IOMMU DMA faults within 10 ms tagged with phantom function `4` (or `2`/`4`/`6` for stride 1) versus phantom function `2` (for stride 2): observe that faults from function `2` trigger `PCI_COMMAND_MASTER` clearing on the real device after 10 faults, whereas faults from function `4` leave `PCI_COMMAND_MASTER` set indefinitely and `pdev->fault.count` unchanged.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `git log -L :pci_get_real_pdev:xen/drivers/passthrough/pci.c`): **unfixed**; identical code at lines `529-546`. `git log -L` pinpoints the exact regression commit `f5234f3633` ("PCI: bring pci_get_real_pdev() in line with pci_get_pdev()"), which replaced the original non-mutating `devfn & ~(8 - stride)` mask from commit `4e9950dc1b` with in-place `sbdf.devfn &= ~stride`.
  - `xsa-history.tsv`: no XSA covers `pci_get_real_pdev()` (XSA-449 touched `assign_device()` phantom rollback).
  - Tracker grep (`/srv/qubes-lab/tracker`): zero existing findings or notes for `pci_get_real_pdev`.

- **Comparison with `r43`:**
  Present with identical vulnerable code in `r43` at `xen/drivers/passthrough/pci.c:526-543` (`stride != pdev->phantom_stride` at `:538`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_get_real_pdev` (top hits: `pci_get_pdev`, `translate_virtual_device`, `alloc_pdev`, `pdev_type`, `assign_virtual_sbdf`, `_scan_pci_devices`, `free_pdev`) and `xenidx.py query --tree r44 "resolve phantom PCI function stride bitmask lookup"` (top hits: `pci_get_real_pdev`, `parse_phantom_dev`, `read_pci_mem_bar`, `pci_multifunction_check`, `map_me_phantom_function`).
  - Also grepped all `phantom_stride` uses across `r44/xen/`: `alloc_pdev` (`:378-410`), `pci_add_device` (`:822`), `deassign_device` (`:922`), `setup_one_hwdom_device` (`:1281`), `iommu_add_device` (`:1504`), `iommu_remove_device` (`:1548`), `assign_device` (`:1636`), `vtd/intremap.c:453`, `amd/iommu_cmd.c:323`, `amd/iommu_init.c:1297`, `amd/pci_amd_iommu.c:243`, `device_tree.c:204`. All other sites iterate forward by adding `phantom_stride` or switch on `phantom_stride` directly; `pci_get_real_pdev()` is the only reverse phantom-to-real lookup and the only instance of this defect.

- **Optional features, modes, or parameters:**
  - IOMMU passthrough: enabled by default on Qubes OS for HVM driver domains (`qubes-core-admin/templates/libvirt/devices/pci.xml`, `qubes-core-admin/qubes/ext/pci.py`); guest cannot disable it.
  - Phantom functions (`PCI_EXP_DEVCAP_PHANTOM` hardware capability or Xen `pci-phantom=` command line): `pci-phantom=` is unset by default in Qubes Xen configuration; hardware `PCI_EXP_DEVCAP_PHANTOM` is auto-detected unconditionally in `alloc_pdev()` (`:376-382`) whenever hardware advertises it. Guest cannot set `pdev->phantom_stride` directly.

- **Ratings:**
  - `defect: high` — Clear regression introduced by `f5234f3633`; mathematically fails on 5 of 17 valid phantom function combinations and directly breaks `pci_check_disable_device()`.
  - `trigger under Qubes defaults: low` — Reachable from a driver domain (`sys-net`/`sys-usb`) under default Qubes config, but requires a passed-through PCIe device supporting `phantom_stride` 1 or 2 and only yields DMA fault-storm DoS mitigation bypass rather than memory corruption or isolation break.

---

## LEAD X44-0160-02 | xen/drivers/passthrough/pci.c:1205 | `pci_check_disable_device()` dereferences `pdev->sbdf` twice after `pcidevs_unlock()` (use-after-free against concurrent `pci_remove_device()`)

- **Path:**
  1. Driver domain (`sys-net`/`sys-usb`) triggers >= 10 IOMMU DMA faults within 10 ms from a passed-through PCIe device, invoking `vtd_fault_tasklet` -> `__do_iommu_page_fault()` (`xen/drivers/passthrough/vtd/iommu.c:1075`) or `amd_iommu_irq_tasklet` -> `parse_event_log_entry()` (`xen/drivers/passthrough/amd/iommu_init.c:578`) -> `pci_check_disable_device()`.
  2. `pci_check_disable_device()` (`xen/drivers/passthrough/pci.c:1181-1207`) acquires `pcidevs_lock()` (`:1187`), finds `pdev`, increments `pdev->fault.count` past `PT_FAULT_THRESHOLD` (`10`), and releases `pcidevs_unlock()` (`:1198`).
  3. Concurrently on another CPU, dom0 removes the device (e.g., PCIe/Thunderbolt/USB4 hot-unplug or SR-IOV VF removal) via `PHYSDEVOP_pci_device_remove` (`xen/drivers/pci/physdev.c:67`) or `PHYSDEVOP_manage_pci_remove` (`xen/arch/x86/physdev.c:486`) -> `pci_remove_device()` (`pci.c:834`, `:849` `pcidevs_lock()`, `:885` `free_pdev()`) -> `xfree(pdev)` (`pci.c:466`).
  4. CPU 1 resumes `pci_check_disable_device()` at lines 1205-1206 and dereferences freed `pdev->sbdf` twice.

- **Attacker control and defect:**
  The attacker (compromised driver domain) controls DMA fault timing and rate to repeatedly drive `pci_check_disable_device()` past `PT_FAULT_THRESHOLD` on CPU 1 while a concurrent device hot-unplug / removal runs `pci_remove_device()` on CPU 2.

  Quoted code (`xen/drivers/passthrough/pci.c:1181-1207`):
  ```c
  void pci_check_disable_device(u16 seg, u8 bus, u8 devfn)
  {
      struct pci_dev *pdev;
      s_time_t now = NOW();
      u16 cword;

      pcidevs_lock();
      pdev = pci_get_real_pdev(PCI_SBDF(seg, bus, devfn));
      if ( pdev )
      {
          if ( now < pdev->fault.time ||
               now - pdev->fault.time > MILLISECS(10) )
              pdev->fault.count >>= 1;
          pdev->fault.time = now;
          if ( ++pdev->fault.count < PT_FAULT_THRESHOLD )
              pdev = NULL;
      }
      pcidevs_unlock();

      if ( !pdev )
          return;

      /* Tell the device to stop DMAing; we can't rely on the guest to
       * control it for us. */
      cword = pci_conf_read16(pdev->sbdf, PCI_COMMAND);
      pci_conf_write16(pdev->sbdf, PCI_COMMAND, cword & ~PCI_COMMAND_MASTER);
  }
  ```

  Consequences:
  - (`shown`) `pdev` has no reference count and is protected solely by `pcidevs_lock()`. After `pcidevs_unlock()` at line 1198, `pci_remove_device()` can immediately unlink and `xfree(pdev)` (`pci.c:885,466`).
  - (`shown`) Lines 1205 and 1206 dereference `pdev->sbdf` twice outside `pcidevs_lock()` without having copied `pdev->sbdf` into a local variable before unlocking.
  - (`inferred`) If the freed `struct pci_dev` slab slot is reallocated or poisoned between lines 1198 and 1205/1206, Xen reads a stale or attacker/other-subsystem-overwritten `sbdf` value and clears `PCI_COMMAND_MASTER` on an arbitrary PCI device (or reads torn/different `sbdf` values on lines 1205 vs 1206, or page-faults if the page was released back to the heap).

- **Preconditions under Qubes defaults:**
  - Attacker controls a driver domain (`sys-net`/`sys-usb`) with a passed-through PCIe device and IOMMU enabled (Qubes default).
  - Requires a concurrent `pci_remove_device()` call from dom0 for the same `(seg, bus, devfn)` during the narrow window between lines 1198 and 1206 (e.g., Thunderbolt/USB4/ExpressCard hot-unplug, or a PCIe device causing link-down hot-remove in dom0 while emitting DMA faults).
  - Could not establish whether a compromised driver domain can itself trigger dom0 `PHYSDEVOP_pci_device_remove` without physical hot-unplug (on hotplug-capable PCIe slots, a driver domain with a passed-through device might trigger surprise link-down/reset, depending on slot hotplug configuration in dom0).

- **Decisive observation for a lab test:**
  Under a debug/KASAN or slab-poisoning build (or with an artificial delay between `pcidevs_unlock()` at `:1198` and `:1205`), trigger >= 10 IOMMU faults from a device while concurrently invoking `PHYSDEVOP_pci_device_remove` for that device from dom0: observe `pdev->sbdf` read from poisoned/freed `struct pci_dev` memory at lines 1205-1206.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `git log -L :pci_check_disable_device:xen/drivers/passthrough/pci.c`): **unfixed**; identical code at lines `1181-1207`.
  - `xsa-history.tsv`: no XSA covers `pci_check_disable_device()`.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero existing findings or notes for `pci_check_disable_device`.

- **Comparison with `r43`:**
  Present with identical vulnerable code in `r43` at `xen/drivers/passthrough/pci.c:1118-1144` (`pcidevs_unlock()` at `:1135`, `pdev->sbdf` dereferenced at `:1142-1143`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_check_disable_device` and `xenidx.py query --tree r44 "dereference pci_dev pointer after releasing pcidevs_unlock"`.
  - Checked every `pcidevs_unlock()` site across `r44/xen/`:
    - `pci_add_device()` (`xen/drivers/passthrough/pci.c:818-822`): **same bug** — dereferences `pdev->sbdf` and `pdev->phantom_stride` after `pcidevs_unlock()` (filed separately as `X44-0160-06`).
    - `amd/iommu_init.c:638-641` (`parse_ppr_log_entry`): has the same pattern, but the post-unlock dereference (`pdev->domain`) is currently commented out.
    - `amd/iommu_init.c:1283-1286` (`amd_iommu_setup_device_table`): `__init` boot-only.
    - `drivers/pci/physdev.c:105-106` (`PHYSDEVOP_pci_device_reset`): acquires `write_lock(&pdev->domain->pci_lock)` before `pcidevs_unlock()`, serializing against `pci_remove_device()` (note: assumes `pdev->domain != NULL`, outside this chunk).
    - All other `pcidevs_unlock()` sites do not dereference `pdev` after unlocking.

- **Optional features, modes, or parameters:**
  - IOMMU DMA fault handling: enabled by default on Qubes OS (`qubes-core-admin/qubes/ext/pci.py`, `xen/.config` `CONFIG_HAS_PCI=y`).
  - Device removal (`PHYSDEVOP_pci_device_remove`): invoked by dom0 Linux kernel on PCIe hot-unplug or SR-IOV teardown; guest cannot call `PHYSDEVOP_pci_device_remove` directly (`XSM_PRIV` at `pci.c:840`).

- **Ratings:**
  - `defect: high` — Unambiguous use-after-free of `pdev` after releasing `pcidevs_lock()`.
  - `trigger under Qubes defaults: low` — Driver domain easily reaches line 1198 via DMA faults, but racing `xfree(pdev)` requires concurrent dom0 `pci_remove_device()` (hot-unplug / SR-IOV teardown) in a tiny instruction window.

---

## LEAD X44-0160-03 | xen/drivers/passthrough/pci.c:567 | `pci_get_pdev()` walks `pseg->alldevs_list` without `pcidevs_lock()` when `is_hardware_domain(d)` (dom0-only locking/UAF bug)

- **Path:**
  1. Dom0 (`hardware_domain`) calls `PHYSDEVOP_map_pirq` (`MAP_PIRQ_TYPE_MSI` / `MAP_PIRQ_TYPE_MULTI_MSI`): `do_physdev_op()` (`xen/arch/x86/physdev.c:317`) -> `physdev_map_pirq()` (`:95`, acquires only `read_lock(&d->pci_lock)` at `:125`, NOT `pcidevs_lock()`) -> `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3020`) -> `map_domain_pirq()` (`:2183`, `:2260`) -> `pci_get_pdev(d, msi->sbdf)`.
     (Alternatively, on PVH dom0 with `X86_EMU_VPCI`: `vpci_read()` at `xen/drivers/vpci/vpci.c:495,498` or `vpci_write()` at `:619,622`, holding only `d->pci_lock`.)
  2. Concurrently on another CPU, dom0 calls `PHYSDEVOP_pci_device_add` / `PHYSDEVOP_pci_device_remove` -> `pci_add_device()` (`pci.c:665`) -> `alloc_pdev()` (`:348`, `list_add(&pdev->alldevs_list, &pseg->alldevs_list)`) or `pci_remove_device()` (`pci.c:834`) -> `free_pdev()` (`:460`, `list_del(&pdev->alldevs_list)` and `:466`, `xfree(pdev)`), holding `pcidevs_lock()` WITHOUT holding `hardware_domain->pci_lock` (e.g., during `alloc_pdev()` before `hardware_domain->pci_lock` is taken, or when removing a device assigned to a domU, `dom_io`, or `NULL`).

- **Attacker control and defect:**
  Dom0-only clear hypervisor bug (not triggerable by an untrusted guest, stub domain, or driver domain under Qubes defaults; dom0 is trusted). When `d` is a non-hardware domain (such as `sys-net`), `pci_get_pdev()` takes the `else` branch at line 572 and walks `d->pdev_list`, which is properly protected by `d->pci_lock`.

  Quoted code (`xen/drivers/passthrough/pci.c:548-578`):
  ```c
  struct pci_dev *pci_get_pdev(const struct domain *d, pci_sbdf_t sbdf)
  {
      struct pci_dev *pdev;

      ASSERT(d || pcidevs_locked());

      if ( !d || is_hardware_domain(d) )
      {
          const struct pci_seg *pseg = get_pseg(sbdf.seg);

          if ( !pseg )
              return NULL;

          list_for_each_entry ( pdev, &pseg->alldevs_list, alldevs_list )
              if ( pdev->sbdf.bdf == sbdf.bdf &&
                   (!d || pdev->domain == d) )
                  return pdev;
      }
      else
          list_for_each_entry ( pdev, &d->pdev_list, domain_list )
              if ( pdev->sbdf.sbdf == sbdf.sbdf )
                  return pdev;

      return NULL;
  }
  ```

  Consequences:
  - (`shown`) Per `xen/include/xen/pci.h:189` and `xen/include/xen/sched.h:494-504`, `d->pci_lock` protects `d->pdev_list`, whereas `pseg->alldevs_list` is protected exclusively by `pcidevs_lock()`. `pci_get_pdev(hardware_domain, sbdf)` walks `pseg->alldevs_list` while callers (`physdev_map_pirq()`, `vpci_read()`, `vpci_write()`) hold only `hardware_domain->pci_lock`.
  - (`shown`) `alloc_pdev()` (`pci.c:348`) adds to `pseg->alldevs_list` and `free_pdev()` (`pci.c:460,466`) removes from `pseg->alldevs_list` and calls `xfree(pdev)` without holding `hardware_domain->pci_lock` (whenever adding a new device or removing a device owned by a domU, `dom_io`, or `NULL`).
  - (`inferred`) Concurrent dom0 MSI mapping (or PVH dom0 vPCI config access) and PCI hotplug add/remove can dereference a freed `struct pci_dev` or follow poisoned `LIST_POISON1` pointers while traversing `pseg->alldevs_list`, crashing Xen.

- **Preconditions under Qubes defaults:**
  - Dom0-only: requires dom0 to perform concurrent `PHYSDEVOP_map_pirq` (MSI) for dom0 and `PHYSDEVOP_pci_device_{add,remove}` (e.g., hotplug/SR-IOV). Under Qubes defaults dom0 is PV64 (vPCI is not used for dom0), so only the `physdev_map_pirq()` path is active on PV64 dom0.
  - Not reachable from untrusted domains: `xsm_map_domain_pirq(XSM_DM_PRIV, dom0)` rejects non-dom0 callers targeting dom0, and `xsm_resource_{plug,unplug}_pci(XSM_PRIV)` rejects non-dom0 callers.

- **Decisive observation for a lab test:**
  On a Xen host, repeatedly invoke dom0 `PHYSDEVOP_map_pirq` (MSI for a dom0 device) on one vCPU while concurrently adding/removing a PCI device (such as an SR-IOV VF assigned to `dom_io` or domU) via `PHYSDEVOP_pci_device_add`/`remove` on another vCPU under a debug/KASAN or `LIST_POISON` trap check: observe `pci_get_pdev()` faulting on `LIST_POISON1` or freed `pdev` while walking `pseg->alldevs_list`.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `git log -L :pci_get_pdev:xen/drivers/passthrough/pci.c`): **unfixed**; identical code at lines `548-578`. Introduced by `8cf6e07389` ("PCI: simplify (and thus correct) pci_get_pdev{,_by_domain}()") before `d->pci_lock` was later introduced as an alternative to `pcidevs_lock()`.
  - `xsa-history.tsv`: no XSA covers this race.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero existing findings for `pci_get_pdev()` locking (`X44-0011-04` covers `PHYSDEVOP_restore_msi` calling `pci_get_pdev(NULL, ...)` before XSM, which does hold `pcidevs_lock()`).

- **Comparison with `r43`:**
  Present with identical vulnerable code in `r43` at `xen/drivers/passthrough/pci.c:545-575`.

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_get_pdev` and `xenidx.py query --tree r44 "iterate alldevs_list or pdev_list under pci_lock without pcidevs_lock"`.
  - Checked `translate_virtual_device()` (`xen/drivers/vpci/vpci.c:176-199`, walks `d->pdev_list` with `ASSERT(rw_is_locked(&d->pci_lock))` — safe), `vpci_read()`/`vpci_write()` (`vpci.c:500,624` also call `pci_get_pdev(dom_xen, sbdf)` under `hardware_domain->pci_lock` rather than `dom_xen->pci_lock`, safe only because `dom_xen->pdev_list` is mutated only during `__init`), and `pci_iterate_devices()` (`pci.c:1910`, host shutdown/crash only).

- **Optional features, modes, or parameters:**
  - `physdev_map_pirq()` path is active on default PV64 dom0 (`CONFIG_HAS_PCI_MSI=y`, `CONFIG_PV=y` in `xen/.config`).
  - `vpci_read()`/`vpci_write()` path requires `X86_EMU_VPCI` (PVH dom0, not Qubes default). Guest cannot change either.

- **Ratings:**
  - `defect: high` — Clear violation of Xen's `pcidevs_lock()` vs `d->pci_lock` locking contract leading to list-walk UAF on `pseg->alldevs_list`.
  - `trigger under Qubes defaults: low` — Strictly dom0-only (outside the untrusted-guest threat model); untrusted domains cannot call `physdev_map_pirq()` on dom0 or add/remove PCI devices.

---

## LEAD X44-0160-04 | xen/drivers/passthrough/pci.c:1148 | `find_upstream_bridge()` unlocked pre-check with `ret = 1` returns `1` with uninitialized `*secbus` and unchanged `*bus`/`*devfn` if `free_pdev()` clears `bus2bridge` concurrently

- **Path:**
  1. PV64 stub domain (`sys-net-dm`/`sys-usb-dm`) binds an MSI for a legacy PCI or PCI-to-PCIe device assigned to its HVM driver domain (`d`): `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317`) -> `physdev_map_pirq()` (`:125`, holds `read_lock(&d->pci_lock)`, NOT `pcidevs_lock()`) -> `allocate_and_map_msi_pirq()` -> `map_domain_pirq()` (`xen/arch/x86/irq.c:2264`) -> `pci_enable_msi()` -> `setup_msi_irq()` -> `msi_msg_to_remap_entry()` -> `set_msi_source_id()` (`xen/drivers/passthrough/vtd/intremap.c:466`, holds `desc->lock` and `iommu->intremap.lock`, NOT `pcidevs_lock()`) -> `find_upstream_bridge(seg, &bus, &devfn, &secbus)`.
  2. Concurrently on another CPU, dom0 removes an upstream legacy/PCIe-to-PCI/PCI-to-PCIe bridge via `pci_remove_device()` -> `free_pdev()` (`pci.c:450-453`), which acquires `pseg->bus2bridge_lock` and clears `pseg->bus2bridge[*bus].map` to `0` (copied from `pseg->bus2bridge[pdev->bus]`).
  3. On CPU 1, `find_upstream_bridge()` passes the unlocked check at line 1148 (`map == 1`), then acquires `pseg->bus2bridge_lock` at line 1151 after `free_pdev()` cleared `map` to `0`, skips the `while` loop at line 1152 completely, and returns `ret = 1` with `*secbus` untouched (uninitialized stack variable) and `*bus`/`*devfn` still set to the endpoint.

- **Attacker control and defect:**
  Quoted code (`xen/drivers/passthrough/pci.c:1135-1167`):
  ```c
  int find_upstream_bridge(u16 seg, u8 *bus, u8 *devfn, u8 *secbus)
  {
      struct pci_seg *pseg = get_pseg(seg);
      int ret = 1;
      unsigned long flags;
      unsigned int cnt = 0;

      if ( *bus == 0 )
          return 0;

      if ( !pseg )
          return -1;

      if ( !pseg->bus2bridge[*bus].map )
          return 0;

      spin_lock_irqsave(&pseg->bus2bridge_lock, flags);
      while ( pseg->bus2bridge[*bus].map )
      {
          *secbus = *bus;
          *devfn = pseg->bus2bridge[*bus].devfn;
          *bus = pseg->bus2bridge[*bus].bus;
          if ( cnt++ >= MAX_BUSES )
          {
              ret = -1;
              goto out;
          }
      }

  out:
      spin_unlock_irqrestore(&pseg->bus2bridge_lock, flags);
      return ret;
  }
  ```

  Consequences:
  - (`shown`) Because line 1148 reads `pseg->bus2bridge[*bus].map` before acquiring `pseg->bus2bridge_lock` at line 1151, while `ret` is already initialized to `1` at line 1138, a concurrent `free_pdev()` clearing `map` causes `while ( pseg->bus2bridge[*bus].map )` (`:1152`) to execute 0 iterations and `find_upstream_bridge()` to return `1` ("found upstream bridge").
  - (`shown`) On this 0-iteration path, `*secbus` is never written (leaving the caller's stack variable uninitialized) and `*bus`/`*devfn` remain the child device's BDF rather than an upstream bridge's BDF.
  - (`inferred`) In `set_msi_source_id()` (`vtd/intremap.c:472-479`), `*secbus` is unused, so it calls `pdev_type(seg, bus, devfn)` on the endpoint itself; if the endpoint is a `DEV_TYPE_PCIe2PCI_BRIDGE` or non-bridge, it programs the IRTE SID with `(bus << 8) | pdev->bus` or `PCI_BDF(bus, devfn)` (which for a non-bridge happens to match the `ret == 0` integrated-device case). Any future caller (or existing caller invoked without `pcidevs_lock()`) that uses `*secbus` when `ret == 1` (as `domain_context_mapping()` and `domain_context_unmap()` do) would use uninitialized stack memory as a bus number.

- **Preconditions under Qubes defaults:**
  - Requires Intel VT-d with interrupt remapping enabled (`set_msi_source_id()`), a passed-through device of type `DEV_TYPE_PCI`, `DEV_TYPE_LEGACY_PCI_BRIDGE`, or `DEV_TYPE_PCI2PCIe_BRIDGE` behind an upstream PCI/PCIe-to-PCI bridge, and concurrent dom0 removal of that upstream bridge while the stub domain calls `PHYSDEVOP_map_pirq` (MSI).
  - Could not establish whether any Qubes setup hot-unplugs a PCIe-to-PCI bridge while a stub domain maps MSIs for a device behind it (most modern Qubes hardware uses native PCIe endpoints, which do not call `find_upstream_bridge()` in `set_msi_source_id()`).

- **Decisive observation for a lab test:**
  Initialize caller `secbus = 0xAA`, pause CPU 1 between line 1148 and line 1151 of `find_upstream_bridge()` while CPU 2 runs `free_pdev()` for the bridge covering `*bus`: observe `find_upstream_bridge()` returning `1` with `secbus` still `0xAA` and `*bus`/`*devfn` unchanged.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `git log -L :find_upstream_bridge:xen/drivers/passthrough/pci.c`): **unfixed**; identical code at lines `1135-1167`. Last touched by `39bc6af3ba48` (XSA-467), which moved `ret = 1` up to the initializer at line 1138 and kept the unlocked pre-check at line 1148.
  - `xsa-history.tsv`: `XSA-467` (`39bc6af3ba48`) fixed IRQ-safety of `bus2bridge_lock` here, proving `find_upstream_bridge()` runs without `pcidevs_lock()`, but left this TOCTOU race in place.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero existing findings for `find_upstream_bridge`.

- **Comparison with `r43`:**
  Present with identical vulnerable code in `r43` at `xen/drivers/passthrough/pci.c:1072-1104`.

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/pci.c:find_upstream_bridge` and `xenidx.py query --tree r44 "check flag before acquiring spin_lock_irqsave then loop while flag"`.
  - Grepped all `bus2bridge` uses across `r44/xen/`: `alloc_pdev()` (`:362-369`) and `free_pdev()` (`:450-453`) access `bus2bridge` exclusively inside `bus2bridge_lock`. `find_upstream_bridge()` line 1148 is the only unlocked read of `bus2bridge`.

- **Optional features, modes, or parameters:**
  - Intel VT-d interrupt remapping: enabled by default on Intel hosts with VT-d (`CONFIG_INTEL_IOMMU=y`).
  - Legacy PCI / PCIe-to-PCI bridge topology: hardware-dependent, not guest-controllable.

- **Ratings:**
  - `defect: medium` — Clear unlocked TOCTOU in a function explicitly synchronized by `bus2bridge_lock` (XSA-467), breaking the `ret == 1` postcondition (`*secbus` initialized).
  - `trigger under Qubes defaults: low` — Requires concurrent dom0 removal of a legacy/PCIe-to-PCI bridge while a stub domain maps MSIs for a device behind it, and `set_msi_source_id()` does not consume `*secbus`.

---

## LEAD X44-0160-05 | xen/drivers/passthrough/pci.c:714 | `pci_add_device()` overwrites `pdev->info` and calls `free_pdev()` on an already-existing assigned `pdev` when `is_virtfn` names a missing PF (dom0-only UAF / list corruption)

- **Path:**
  1. Dom0 (`XSM_PRIV`) invokes `PHYSDEVOP_pci_device_add` (`xen/drivers/pci/physdev.c:53`) or `PHYSDEVOP_manage_pci_add_ext` (`xen/arch/x86/physdev.c:506`) with `(seg, bus, devfn)` matching an already-registered `struct pci_dev` (discovered during `_scan_pci_devices()` or a previous `pci_add_device()`, and already linked on `pdev->domain->pdev_list`, e.g., `hardware_domain`, `dom_io`, or a domU) and with `is_virtfn = true` and a non-existent `physfn.{bus,devfn}`.
  2. `pci_add_device()` (`xen/drivers/passthrough/pci.c:665-832`) passes `xsm_resource_plug_pci(XSM_PRIV, ...)` (`:683`), acquires `pcidevs_lock()` (`:689`), and calls `alloc_pdev(pseg, bus, devfn)` (`:693`), which returns the **existing** `pdev` (`pci.c:324-326`).
  3. Line 701 overwrites `pdev->info = *info`, line 705 finds `pf_pdev == NULL`, and line 714 calls `free_pdev(pseg, pdev)`.

- **Attacker control and defect:**
  Dom0-only clear bug (untrusted domains, including PV64 stub domains, are rejected at line 683 by `xsm_resource_plug_pci(XSM_PRIV, ...)` returning `-EPERM`).

  Quoted code (`xen/drivers/passthrough/pci.c:693-728`):
  ```c
      pdev = alloc_pdev(pseg, bus, devfn);
      if ( !pdev )
          goto out;

      pdev->node = node;

      if ( info )
      {
          pdev->info = *info;
          if ( pdev->info.is_virtfn )
          {
              struct pci_dev *pf_pdev =
                  pci_get_pdev(NULL, PCI_SBDF(seg, info->physfn.bus,
                                              info->physfn.devfn));

              if ( !pf_pdev )
              {
                  printk(XENLOG_WARNING
                         "Attempted to add SR-IOV VF %pp without PF %pp\n",
                         &pdev->sbdf,
                         &PCI_SBDF(seg, info->physfn.bus, info->physfn.devfn));
                  free_pdev(pseg, pdev);
                  ret = -ENODEV;
                  goto out;
              }

              if ( !pdev->pf_pdev )
              {
                  pdev->pf_pdev = pf_pdev;

                  /* VF inherits its 'is_extfn' from PF */
                  pdev->info.is_extfn = pf_pdev->info.is_extfn;

                  list_add(&pdev->vf_list, &pf_pdev->vf_list);
              }
  ```

  Consequences:
  - (`shown`) `free_pdev(pseg, pdev)` (`pci.c:436-467`) unlinks `pdev->alldevs_list`, frees `pdev->msix`, executes `list_del(&pdev->vf_list)` (because line 701 just set `pdev->info.is_virtfn = true`), and calls `xfree(pdev)` — WITHOUT unlinking `pdev->domain_list` from `pdev->domain->pdev_list`, WITHOUT calling `vpci_deassign_device()`, `pci_cleanup_msi()`, or `iommu_remove_device()`, and WITHOUT checking if `pdev` was a PF with active VFs on `pdev->vf_list`.
  - (`shown`) If `pdev` was already assigned to `hardware_domain` (or any domU / `dom_io`), `pdev->domain->pdev_list` retains a dangling pointer to the freed `struct pci_dev`, and any active MSI/IOMMU/vPCI state still references freed `pdev` and `pdev->msix`.
  - (`shown`) Additionally, if `info->physfn` equals `(bus, devfn)` (`pf_pdev == pdev`), line 726 calls `list_add(&pdev->vf_list, &pf_pdev->vf_list)`, corrupting `pdev->vf_list` into a broken self-linked node.
  - (`inferred`) Subsequent domain `pdev_list` traversals (`pci_get_pdev`, `pci_release_devices`, `vpci`, or `pci_remove_device`) trigger Xen heap UAF and crash.

- **Preconditions under Qubes defaults:**
  - Dom0-only: requires dom0 control domain privilege (`XSM_PRIV`) to pass line 683 and issue `PHYSDEVOP_pci_device_add` / `PHYSDEVOP_manage_pci_add_ext` with `XEN_PCI_DEV_VIRTFN` / `is_virtfn = 1` for an existing device's BDF and a missing (or self) PF BDF.
  - Not reachable from any untrusted guest, stub domain, or driver domain.

- **Decisive observation for a lab test:**
  From dom0, call `PHYSDEVOP_pci_device_add` for an already-known device BDF (assigned to dom0) with `flags = XEN_PCI_DEV_VIRTFN` and a non-existent `physfn` BDF: observe `-ENODEV` returned while `pdev` has been freed by `free_pdev()` yet remains linked on `hardware_domain->pdev_list`, causing a subsequent `pci_get_pdev()` or `xl pci-list` / teardown walk to dereference freed memory.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **unfixed**; identical code at lines `693-728`. Commit `8fe330a4da` ("xen/pci: remove logic catering to adding VF without PF") simplified the `!pf_pdev` branch to call `free_pdev()` directly without checking whether `pdev` was newly allocated.
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero existing findings for this defect (`EXP-U41/xen-sriov-audit.md` only summarizes the old r43 recursive PF-add path).

- **Comparison with `r43`:**
  Present in `r43` (`xen/drivers/passthrough/pci.c:696-731`) on the failure branch of recursive `pci_add_device()` (`:715` and `:727`, where `free_pdev(pseg, pdev)` is likewise called on an existing `pdev` without checking whether `alloc_pdev()` created it) and at `:740` for `pf_pdev == pdev`. Easier to trigger in `r44` because `!pf_pdev` immediately calls `free_pdev()`.

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_add_device` and `xenidx.py query --tree r44 "free_pdev on existing pci_dev still linked on domain pdev_list"`.
  - Checked the only other caller of `free_pdev()`, `pci_remove_device()` (`pci.c:875-885`): properly unlinks `pdev->domain_list`, calls `vpci_deassign_device()`, `pci_cleanup_msi()`, and `iommu_remove_device()`, and checks `!list_empty(&pdev->vf_list)` before calling `free_pdev()`. No other caller of `free_pdev()` exists.

- **Optional features, modes, or parameters:**
  - `PHYSDEVOP_pci_device_add` / `PHYSDEVOP_manage_pci_add_ext`: enabled by default for dom0 (`CONFIG_HAS_PCI=y`). Guest cannot reach past `xsm_resource_plug_pci(XSM_PRIV)` at `:683`.

- **Ratings:**
  - `defect: high` — Unconditionally calls `free_pdev()` on an existing assigned `pdev`, leaving dangling pointers in `domain->pdev_list`, MSI, vPCI, and IOMMU state.
  - `trigger under Qubes defaults: low` — Strictly dom0-only (`XSM_PRIV`); untrusted domains are blocked at line 683.

---

## LEAD X44-0160-06 | xen/drivers/passthrough/pci.c:821 | `pci_add_device()` dereferences `pdev->sbdf` and `pdev->phantom_stride` after `pcidevs_unlock()` (dom0-only UAF)

- **Path:**
  1. Dom0 (`XSM_PRIV`) calls `PHYSDEVOP_pci_device_add` (`xen/drivers/pci/physdev.c:53`) or `PHYSDEVOP_manage_pci_add[_ext]` (`xen/arch/x86/physdev.c:475,506`) -> `pci_add_device()` (`xen/drivers/passthrough/pci.c:665-832`).
  2. `pci_add_device()` completes with `ret == 0` and releases `pcidevs_unlock()` at line 818.
  3. Concurrently on another CPU, dom0 invokes `pci_remove_device()` (`pci.c:834`, `:849` `pcidevs_lock()`, `:885` `free_pdev()`) -> `xfree(pdev)` (`pci.c:466`).
  4. CPU 1 executes lines 821-822, dereferencing freed `pdev->sbdf` and `pdev->phantom_stride`.

- **Attacker control and defect:**
  Dom0-only clear bug (untrusted domains are rejected at line 683 by `xsm_resource_plug_pci(XSM_PRIV, ...)`).

  Quoted code (`xen/drivers/passthrough/pci.c:817-831`):
  ```c
  out:
      pcidevs_unlock();
      if ( !ret )
      {
          printk(XENLOG_DEBUG "PCI add %s %pp\n", type, &pdev->sbdf);
          while ( pdev->phantom_stride )
          {
              func += pdev->phantom_stride;
              if ( PCI_SLOT(func) )
                  break;
              printk(XENLOG_DEBUG "PCI phantom %pp\n",
                     &PCI_SBDF(seg, bus, slot, func));
          }
      }
      return ret;
  ```

  Consequences:
  - (`shown`) After `pcidevs_unlock()` at line 818, lines 821, 822, and 824 dereference `pdev->sbdf` and `pdev->phantom_stride` without holding `pcidevs_lock()` (or copying `phantom_stride` into a local variable and using `&PCI_SBDF(seg, bus, slot, func)` before unlocking).
  - (`inferred`) If `pci_remove_device()` frees `pdev` concurrently, lines 821-824 read freed xenheap memory; if `pdev->phantom_stride` is overwritten with an unexpected non-zero value (e.g., `0x00` vs non-zero or a value causing up to 8 iterations), it logs corrupted data or faults if the page is unmapped.

- **Preconditions under Qubes defaults:**
  - Dom0-only: requires dom0 (`XSM_PRIV`) to issue concurrent `PHYSDEVOP_pci_device_add` and `PHYSDEVOP_pci_device_remove` for the same `(seg, bus, devfn)`.
  - Not reachable from any untrusted guest, stub domain, or driver domain.

- **Decisive observation for a lab test:**
  Under a debug/KASAN or slab-poisoning build with a race delay between `pcidevs_unlock()` (`:818`) and line `821`, run `PHYSDEVOP_pci_device_add` and `PHYSDEVOP_pci_device_remove` concurrently from dom0 for the same BDF: observe a UAF read of `pdev->sbdf` and `pdev->phantom_stride` at lines 821-822.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **unfixed**; identical code at lines `818-831`.
  - `xsa-history.tsv`: no XSA covers this race.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero existing findings for post-unlock `pdev` dereference in `pci_add_device()`.

- **Comparison with `r43`:**
  Present with identical vulnerable code in `r43` at `xen/drivers/passthrough/pci.c:828-840`.

- **Variants:**
  - Same variant search as `X44-0160-02` (`xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_add_device` and `xenidx.py query --tree r44 "dereference pci_dev pointer after releasing pcidevs_unlock"`): the other live runtime variant is `pci_check_disable_device()` (`pci.c:1198-1206`, `X44-0160-02`).

- **Optional features, modes, or parameters:**
  - `PHYSDEVOP_pci_device_add` / `remove`: dom0-only (`XSM_PRIV`), enabled by default (`CONFIG_HAS_PCI=y`). Guest cannot reach past line 683.

- **Ratings:**
  - `defect: medium` — Clear post-unlock `pdev` dereference, trivial to fix by moving the `printk` block before `pcidevs_unlock()` or using local `PCI_SBDF` and cached `phantom_stride`.
  - `trigger under Qubes defaults: low` — Strictly dom0-only (`XSM_PRIV`), requiring concurrent add/remove of the same BDF from dom0.
