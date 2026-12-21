# Findings — Chunk X44-0133 (`xen/common/memory.c:1401-2164`, tree `r44`)

## Verification of `scope.tsv` Reachability Note

`scope.tsv` records the following reachability note for `xen/common/memory.c` (class `G`):
> `memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`

Checking this note against `r44` (`xen/common/memory.c:1401-2164` and `xen/.config`) found three discrepancies:
1. **`XENMEM_access_op` is compiled out (`-ENOSYS`) for all domains, stub domains included:** In the Qubes x86 build, `CONFIG_VM_EVENT` is not set (`xen/.config` / `xen/include/generated/autoconf.h`). Consequently, `mem_access_memop()` in `xen/include/xen/mem_access.h:101-106` is compiled as a `static inline` stub that unconditionally returns `-ENOSYS` when called from `do_memory_op()` (`xen/common/memory.c:1811`). Even if `CONFIG_VM_EVENT` were enabled, `xen/common/mem_access.c:55` requires `vm_event_check_ring(d->vm_event_monitor)`, which only dom0 can enable via `XEN_DOMCTL_vm_event_op`.
2. **PoD can be activated at runtime by a PV64 stub domain without toolstack configuration:** In `do_memory_op()` (`xen/common/memory.c:1588-1596`), `XENMEM_populate_physmap` with `XENMEMF_populate_on_demand` is gated only by `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` and `d != curr_d` (`populate_physmap()`, `xen/common/memory.c:283`). Under Qubes' default dummy XSM policy (`XSM_TARGET` falls through to `XSM_DM_PRIV`), a PV64 stub domain can mark GFNs of a non-passthrough HVM target domain as `p2m_populate_on_demand` even when PoD was never configured (see `LEAD X44-0133-02`).
3. **`XENMEM_reserved_device_memory_map` is reachable by every qube:** Although guarded in `xen/include/public/memory.h:580-614` under `#if defined(__XEN__) || defined(__XEN_TOOLS__)` as a toolstack interface, neither `do_memory_op()` (`xen/common/memory.c:1995-2020`) nor `compat_memory_op()` (`xen/common/compat/memory.c:382-407`) performs an XSM or domain-privilege check (see `LEAD X44-0133-01`).

---

## LEAD X44-0133-01 | xen/common/memory.c:1995 | XENMEM_reserved_device_memory_map has no XSM or privilege check, exposing host RMRR/IVMD PFN ranges and an unpreempted AMD-Vi pcidevs_lock loop to any qube

- **Path from attacker to line:**
  - **64-bit HVM or PVH qube / driver domain:** Guest kernel hypercall `__HYPERVISOR_memory_op` -> `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-33`, which rejects only `XENMEM_machphys_mapping`) -> `do_memory_op()` (`xen/common/memory.c:1550`) -> `case XENMEM_reserved_device_memory_map:` (`xen/common/memory.c:1995-2020`) -> `iommu_get_reserved_device_memory(get_reserved_device_memory, &grdm)` (`xen/common/memory.c:2010-2011` -> `xen/drivers/passthrough/iommu.c:678-690`) -> `intel_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/vtd/dmar.c:1155-1181`) or `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:694-768`) -> `get_reserved_device_memory()` (`xen/common/memory.c:1227-1254`).
  - **PV64 stub domain:** Guest hypercall `__HYPERVISOR_memory_op` -> PV hypercall dispatch (`xen/arch/x86/pv/hypercall.c`) -> `do_memory_op()` (`xen/common/memory.c:1550, 1995-2020`).
  - **32-bit compat HVM/PVH vCPU:** `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:35`) -> `compat_memory_op()` (`xen/common/compat/memory.c:57, 382-407`) -> `iommu_get_reserved_device_memory(get_reserved_device_memory, &grdm)` (`xen/common/compat/memory.c:397-398`).

- **What the attacker controls and what goes wrong:**
  The caller supplies `cmd = XENMEM_reserved_device_memory_map` (`27`) and a guest pointer `arg` to `struct xen_reserved_device_memory_map` containing `flags` (`0` or `XENMEM_RDM_ALL`), `nr_entries`, `buffer`, and `dev.pci.{seg, bus, devfn}`. Although `xen/include/public/memory.h:580-614` places `XENMEM_reserved_device_memory_map` inside `#if defined(__XEN__) || defined(__XEN_TOOLS__)` for toolstack use (`xc_reserved_device_memory_map` in `tools/libs/ctrl/xc_domain.c:772`), `do_memory_op()` performs no `xsm_*` check and no `is_control_domain()` / `is_hardware_domain()` check:
  ```c
  /* xen/common/memory.c:1994-2021 */
  #ifdef CONFIG_HAS_PASSTHROUGH
      case XENMEM_reserved_device_memory_map:
      {
          struct get_reserved_device_memory grdm;

          if ( unlikely(start_extent) )
              return -EINVAL;

          if ( copy_from_guest(&grdm.map, arg, 1) ||
               !guest_handle_okay(grdm.map.buffer, grdm.map.nr_entries) )
              return -EFAULT;

          if ( grdm.map.flags & ~XENMEM_RDM_ALL )
              return -EINVAL;

          grdm.used_entries = 0;
          rc = iommu_get_reserved_device_memory(get_reserved_device_memory,
                                                &grdm);
  ```
  And on AMD-Vi hosts, `amd_iommu_get_reserved_device_memory()` iterates over every entry up to `ivrs_bdf_entries` (up to `65,536` BDFs in segment 0) without preemption, acquiring `pcidevs_lock()` whenever `ivrs_mappings[bdf].iommu` is NULL:
  ```c
  /* xen/drivers/passthrough/amd/iommu_map.c:702-723 */
      for ( bdf = 0; bdf < ivrs_bdf_entries; ++bdf )
      {
          pci_sbdf_t sbdf = PCI_SBDF(seg, bdf);
          const struct ivrs_unity_map *um = ivrs_mappings[bdf].unity_map;
          unsigned int req = ivrs_mappings[bdf].dte_requestor_id;
          const struct amd_iommu *iommu = ivrs_mappings[bdf].iommu;
          int rc;

          if ( !iommu )
          {
              /* May need to trigger the workaround in find_iommu_for_device(). */
              const struct pci_dev *pdev;

              pcidevs_lock();
              pdev = pci_get_pdev(NULL, sbdf);
              pcidevs_unlock();
  ```
  Consequences:
  1. (`shown`) **Host physical RMRR/IVMD MFN range and PCI SBDF disclosure to any unprivileged qube:** With `flags = XENMEM_RDM_ALL`, `get_reserved_device_memory()` (`xen/common/memory.c:1227-1254`) copies every host ACPI DMAR RMRR range (Intel VT-d, `dmar.c:1162-1178`), AMD IVRS unity-map / exclusion range (`iommu_map.c:740-761`), and extra Xen-registered reserved device range (such as Xen's xHCI DbC DMA buffer registered via `iommu_add_extra_reserved_device_memory()` at `xen/drivers/char/xhci-dbc.c:1443`) as `{start_pfn, nr_pages}` machine PFNs to the guest's `buffer`, and writes total entry count into `grdm.map.nr_entries`. With `flags = 0`, probing `dev.pci.{seg, bus, devfn}` reveals which host PCI SBDFs own reserved DMA regions.
  2. (`shown`) **Unpreempted `ivrs_bdf_entries` (up to 65,536) loop taking global `pcidevs_lock()` on AMD-Vi:** Every invocation on an AMD-Vi host with `iommu_enabled` runs `0 .. ivrs_bdf_entries - 1` synchronously with no `hypercall_preempt_check()`, taking and releasing the global `pcidevs_lock()` and scanning `pci_get_pdev(NULL, sbdf)` for every unpopulated BDF, plus a minor native/compat count bug in `xen/common/compat/memory.c:27-54` where `get_reserved_device_memory()` omits `if ( !nr ) return 1;` and increments `used_entries` on AMD's `func(0, 0, sbdf.sbdf, ctxt)` probe calls (`iommu_map.c:725, 733`), causing 32-bit compat callers on AMD to receive inflated `nr_entries` / `-ENOBUFS` and `{0, 0}` entries written into `buffer`.
  3. (`inferred`) **Cross-CPU `pcidevs_lock` contention and hypervisor latency spikes on AMD hosts:** Repeated calls from multiple unprivileged guest vCPUs contend on the global `pcidevs_lock` across tens of thousands of iterations per hypercall, delaying dom0 / passthrough PCI operations and stalling physical CPUs.

- **Preconditions under Qubes defaults:**
  - Any untrusted PVH AppVM, HVM qube, PV64 stub domain, or driver domain (`sys-net`, `sys-usb`).
  - `CONFIG_HAS_PASSTHROUGH=y` (enabled in Qubes `xen/.config`) and host `iommu_enabled == true` (required and enabled on Qubes OS hardware; if `iommu_enabled` is false, e.g., in nested VMs without vIOMMU, `iommu_get_reserved_device_memory()` returns `0` with `used_entries = 0`).
  - For consequence 1, the host firmware must report at least one RMRR (common on Intel systems with integrated graphics or USB controllers) or IVMD / exclusion range (or `xhci` DbC active). For consequences 2 and 3, the host must use AMD-Vi (`amd_iommu_get_reserved_device_memory`).
  - Could not establish from source alone: typical wall-clock duration of one 65,536-BDF `pcidevs_lock` + `pci_get_pdev` sweep on bare-metal AMD hardware (`amd1bm`) under multi-vCPU contention.

- **Decisive observation for a lab test:**
  - From an unprivileged PVH AppVM on an Intel VT-d or AMD-Vi Qubes host (`iommu_enabled`), invoke `__HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, ...)` with `flags = XENMEM_RDM_ALL` and observe return code `0` (or `-ENOBUFS` when `nr_entries = 0`) rather than `-EPERM`, returning non-zero host RMRR/IVMD machine PFN ranges when present on the host; on an AMD-Vi host (`amd1bm`), also observe a 32-bit compat invocation returning `{start_pfn = 0, nr_pages = 0}` probe entries (`used_entries > 0` even when no IVMD unity maps exist) and measure hypercall latency / `pcidevs_lock` hold time.

- **Duplicate search:**
  - **Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen` `dev-qubes` `119f9b8f47`, Xen 4.23-unstable):** Unchanged since introduction in commit `9568438113` (`introduce XENMEM_reserved_device_memory_map`); `xen/common/memory.c:1975-2000` still has no XSM or privilege check.
  - **`xsa-history.tsv`:** None of the 20 XSAs on `xen/common/memory.c` or 4 XSAs on `xen/common/compat/memory.c` touch `XENMEM_reserved_device_memory_map`.
  - **Tracker & earlier reviews (`/srv/qubes-lab/tracker`, `JUDGE-QUEUE`, `earlier-reviews.tsv`):** No tracker advisory, proof, or `JUDGE-QUEUE` item covers `XENMEM_reserved_device_memory_map`. `EXP-U19/covered-clean.md:73` noted that `XENMEM_reserved_device_memory_map` lacks an XSM check and exposes firmware ACPI RMRR/IVMD PFN ranges, but treated it as clean without inspecting `xhci-dbc.c:1443`, `amd_iommu_get_reserved_device_memory()`'s unpreempted 65,536-BDF `pcidevs_lock()` loop, or the compat `nr == 0` probe entry bug.

- **Comparison with `r43`:**
  - `r43` has identical code at `/srv/lanes/xenwave/trees/r43/xen/common/memory.c:1838-1863` (`get_reserved_device_memory` at `:1073-1100`), `/srv/lanes/xenwave/trees/r43/xen/common/compat/memory.c:27-54, 382-407`, and `/srv/lanes/xenwave/trees/r43/xen/drivers/passthrough/amd/iommu_map.c:694-768`.

- **Variants (`xenidx.py similar` and `query`):**
  - Ran `xenidx.py similar r44:xen/common/memory.c:do_memory_op -k 15` and `xenidx.py query --tree r44 "memory or iommu hypercall sub-operation without xsm permission or hardware domain check" -k 15`:
    - `compat_memory_op` (`xen/common/compat/memory.c:382-407`): **same defect** (handles `XENMEM_reserved_device_memory_map` directly without XSM check, plus omits `if ( !nr ) return 1;` at `:27-54`).
    - `arch_memory_op` (`xen/arch/x86/mm.c:4757-4981`): checked all sub-ops — `XENMEM_machine_memory_map` checks `xsm_machine_memory_map(XSM_PRIV)` (`:4846`); `XENMEM_set_pod_target`/`get_pod_target` check `XSM_PRIV` (`:4938, :4947`); `XENMEM_get_mfn_from_pfn` (Qubes patch 1200) checks `is_hardware_domain`; `XENMEM_machphys_mapping` is blocked in `hvm_memory_op` (`:28`) and hides `max_page - 1` behind `is_hardware_domain` (`:4912`).
    - `subarch_memory_op` (`xen/arch/x86/x86_64/mm.c:937-1042`): `XENMEM_machphys_mfn_list` (`:949-988`) is unprivileged PV ABI for mapping the read-only M2P table, though `hvm_memory_op()` does not block it for HVM/PVH guests (unlike `XENMEM_machphys_mapping`), allowing HVM/PVH guests to read the M2P L2/L3 page-table MFNs and `max_page` extent count.
    - `iommu_do_domctl` (`xen/drivers/passthrough/iommu.c:628-647`): reached only through `do_domctl()`, which enforces `xsm_domctl` at entry.

- **Qubes defaults for optional features/modes/parameters:**
  - `CONFIG_HAS_PASSTHROUGH`: `y` in `xen/.config` (build-time; guest cannot change).
  - `CONFIG_XSM`: not set in `xen/.config` (uses `xen/include/xsm/dummy.h`; even with `CONFIG_XSM=y`, `do_memory_op` has no XSM hook in `XENMEM_reserved_device_memory_map`; guest cannot change).
  - AppVM virtualization mode: `pvh` by default (`qubes-core-admin/qubes/vm/qubesvm.py:261-269`), `hvm` when PCI devices are assigned; guest cannot change.
  - Host IOMMU (`iommu_enabled`): enabled by default on Qubes OS hardware (`qubes-vmm-xen` / Xen boot requirement); guest cannot change.

- **Ratings:**
  - `defect: high` — `XENMEM_reserved_device_memory_map` is explicitly marked as a `__XEN_TOOLS__` toolstack interface in `public/memory.h:580-614`, yet both native and compat handlers omit any privilege/XSM check (and compat omits the `!nr` probe guard used by AMD-Vi).
  - `trigger under Qubes defaults: high` — Every PVH, HVM, stub, and driver domain on a standard Qubes OS 4.3 / 4.4 host reaches `iommu_get_reserved_device_memory()` directly via `__HYPERVISOR_memory_op(27, ...)`.

---

## LEAD X44-0133-02 | xen/common/memory.c:1588 | XENMEM_populate_physmap allows a PV64 stub domain to invoke XENMEMF_populate_on_demand at MAX_ORDER, running 262,144 unpreempted P2M updates per extent

- **Path from attacker to line:**
  - Compromised PV64 stub domain (`<vm>-dm`) hypercall `__HYPERVISOR_memory_op(XENMEM_populate_physmap, &reservation)` -> PV64 hypercall table (`xen/arch/x86/pv/hypercall.c`) -> `do_memory_op()` (`xen/common/memory.c:1550, 1563`) -> `rcu_lock_domain_by_any_id(reservation.domid)` (`xen/common/memory.c:1574`) -> sets `args.memflags |= MEMF_populate_on_demand` (`xen/common/memory.c:1588-1590`) -> `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` (`xen/common/memory.c:1592` -> `xen/include/xsm/dummy.h:84-96, 243-248`, which allows `curr_d->target == d`) -> `populate_physmap(&args)` (`xen/common/memory.c:1613` -> `xen/common/memory.c:229`) -> bypasses `max_order(curr_d)` up to `MAX_ORDER` (`xen/common/memory.c:242-244`) -> passes `if ( d == curr_d )` (`xen/common/memory.c:283`) -> `guest_physmap_mark_populate_on_demand(d, gpfn, a->extent_order)` (`xen/common/memory.c:287-288` -> `xen/arch/x86/mm/p2m-pod.c:1395-1416`) -> `mark_populate_on_demand(d, gfn, chunk_order)` (`xen/arch/x86/mm/p2m-pod.c:1409` -> `1320-1392`).

- **What the attacker controls and what goes wrong:**
  The stub domain supplies `reservation.domid` (its target HVM domain `d`), `reservation.mem_flags = XENMEMF_populate_on_demand`, `reservation.extent_order = 18` (`MAX_ORDER` on x86_64, `2 * PAGETABLE_ORDER`), `reservation.nr_extents >= 1`, and an odd unused GPFN (e.g. `gpfn = 0x200001`) in `reservation.extent_start[0]`:
  ```c
  /* xen/common/memory.c:1588-1596 */
          if ( op == XENMEM_populate_physmap
               && (reservation.mem_flags & XENMEMF_populate_on_demand) )
              args.memflags |= MEMF_populate_on_demand;

          if ( xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d) )
          {
              rcu_unlock_domain(d);
              return start_extent;
          }
  ```
  ```c
  /* xen/common/memory.c:242-244, 280-290 */
      if ( a->extent_order > (a->memflags & MEMF_populate_on_demand ? MAX_ORDER :
                              max_order(curr_d)) )
          return;
  ...
          if ( a->memflags & MEMF_populate_on_demand )
          {
              /* Disallow populating PoD pages on oneself. */
              if ( d == curr_d )
                  goto out;

              if ( is_hvm_domain(d) &&
                   guest_physmap_mark_populate_on_demand(d, gpfn,
                                                         a->extent_order) < 0 )
                  goto out;
          }
  ```
  ```c
  /* xen/arch/x86/mm/p2m-pod.c:1398-1414 */
      unsigned long left = 1UL << order;
      unsigned int chunk_order = ffsl(gfn | left) - 1;
      ...
      do {
          rc = mark_populate_on_demand(d, gfn, chunk_order);

          left -= 1UL << chunk_order;
          gfn += 1UL << chunk_order;
      } while ( !rc && left );
  ```
  XSA-158 (`4a578b316eb9`) restricted `extent_order` for DomUs and stub domains to `max_order(curr_d)` (`CONFIG_DOMU_MAX_ORDER = 9`, 512 pages), leaving `MAX_ORDER` (`18` on x86_64, `262,144` pages = 1 GiB) enabled for `MEMF_populate_on_demand` under the assumption that only a control domain populates PoD entries. Because `do_memory_op()` checks `XSM_TARGET` instead of `XSM_PRIV` (or `is_control_domain(curr_d)`) for `XENMEMF_populate_on_demand`, a PV64 stub domain (`curr_d != d`, `curr_d->target == d`) reaches `guest_physmap_mark_populate_on_demand(d, gpfn, 18)`.
  Consequences:
  1. (`shown`) **262,144 unpreempted 4 KiB P2M modifications in one hypercall extent:** When `gpfn` is odd, `chunk_order = ffsl(gfn | left) - 1` evaluates to `0` and is never recomputed inside the `do ... while` loop. Because `populate_physmap()` checks `hypercall_preempt_check()` only between extents (`xen/common/memory.c:271`) and `guest_physmap_mark_populate_on_demand()` has no preemption check, one single extent runs up to `262,144` (`2^18`) back-to-back calls to `mark_populate_on_demand(d, gfn, 0)` (each locking/unlocking `gfn_lock` and `pod_lock`, walking/allocating EPT/NPT tables via `p2m_set_entry`, and looping `for_each_vcpu(d, v)` in `ioreq_request_mapcache_invalidate(d)`). Even for an aligned `gpfn`, `mark_populate_on_demand()` scans up to `262,144` 4 KiB entries under `gfn_lock` (`p2m-pod.c:1333-1352`) without preemption if the range was previously shattered to 4 KiB entries.
  2. (`shown`) **Runtime PoD activation without PoD cache on an HVM target:** Marks GFNs of a running non-passthrough HVM domain as `p2m_populate_on_demand` with `p2m->pod.entry_count > 0` and `p2m->pod.count == 0`, triggering `p2m_pod_emergency_sweep()` / `domain_crash(d)` on guest fault (within the stub domain's existing control over its own target HVM guest, unlike the host physical CPU stall in consequence 1).
  3. (`inferred`) **Host physical CPU stall / soft-lockup DoS:** Repeated `order = 18` calls from a compromised stub domain monopolize a physical CPU in Ring -1 without preemption for long intervals and hold `p2m_lock(p2m)` across 262k-page scans.

- **Preconditions under Qubes defaults:**
  - Attacker runs in a compromised PV64 stub domain (`<vm>-dm`) whose target `d` is an HVM qube **without** PCI passthrough or arch I/O resources.
  - Note on driver domains (`sys-net`, `sys-usb`): `guest_physmap_mark_populate_on_demand()` (`xen/arch/x86/mm/p2m-pod.c:1405-1406`) rejects targets where `has_arch_pdevs(d) || has_arch_io_resources(d)` with `-ENOTEMPTY`. On real Qubes hardware where `sys-net` and `sys-usb` have PCI devices attached, their stub domains get `-ENOTEMPTY`. Any HVM qube *without* PCI passthrough (e.g., standalone HVM / Windows qube, HVM ISO boot qube, or an HVM qube with `virt_mode=hvm` and no PCI devices) has `!has_arch_pdevs(d) && !has_arch_io_resources(d)` and satisfies the precondition.
  - Could not establish from source alone: exact millisecond duration of one `order = 18` unaligned call on bare-metal Intel/AMD hosts before the target domain's HAP paging pool runs out of intermediate page-table pages.

- **Decisive observation for a lab test:**
  - From the PV64 stub domain of a non-passthrough HVM qube, invoke `__HYPERVISOR_memory_op(XENMEM_populate_physmap, ...)` with `domid = target_hvm_domid`, `mem_flags = XENMEMF_populate_on_demand`, `extent_order = 18`, `nr_extents = 1`, and an odd `gpfn` above the guest's RAM, and measure the non-preempted hypercall execution time and `p2m->pod.entry_count` increase (vs immediate rejection when `extent_order > 9` without `XENMEMF_populate_on_demand`).

- **Duplicate search:**
  - **Known audit finding (duplicate of `EXP-U4-04`):** Tracked in `/srv/qubes-lab/tracker/proofs/xenproject__xen__pod-order-and-chunk/README.md`, `work/FINDINGS-SWEEP/FINDINGS.csv:116`, `work/XEN-RECHECK-20261221/RECHECK.md:210`, and mailed to `xen-devel` on 13 Dec (`https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00937.html`). Recorded here per chunk ledger completeness rules; no new queue item is needed.
  - **Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen` `dev-qubes` `119f9b8f47`, Xen 4.23-unstable):** Still unfixed (`xen/common/memory.c:242-244, 1568-1576` and `xen/arch/x86/mm/p2m-pod.c:1395-1416` are unchanged).
  - **`xsa-history.tsv`:** XSA-30 (`54c82f996207`, error handling in `guest_physmap_mark_populate_on_demand`) and XSA-158 (`4a578b316eb9`, `max_order` split); XSA-158 explicitly left `MEMF_populate_on_demand ? MAX_ORDER` in place.

- **Comparison with `r43`:**
  - `r43` has identical code at `/srv/lanes/xenwave/trees/r43/xen/common/memory.c:241-243, 1434-1442` and `/srv/lanes/xenwave/trees/r43/xen/arch/x86/mm/p2m-pod.c:1395-1416`.

- **Variants (`xenidx.py similar` and `query`):**
  - Ran `xenidx.py similar r44:xen/common/memory.c:do_memory_op -k 15` and `xenidx.py query --tree r44 "extent_order MAX_ORDER loop over pages without hypercall_preempt_check" -k 15`:
    - `increase_reservation` (`xen/common/memory.c:115-160`), `decrease_reservation` (`xen/common/memory.c:566-615`), and `memory_exchange` (`xen/common/memory.c:662-957`): all enforce `max_order(curr_d)` (`9` for stub domains) with no flag bypass.
    - `XENMEM_set_pod_target` / `XENMEM_get_pod_target` (`arch_memory_op`, `xen/arch/x86/mm.c:4921-4964`): properly enforce `xsm_set_pod_target(XSM_PRIV, d)` / `xsm_get_pod_target(XSM_PRIV, d)` (dom0 only), confirming that PoD management was intended to be restricted to `XSM_PRIV` rather than `XSM_TARGET`.

- **Qubes defaults for optional features/modes/parameters:**
  - Stub domain mode for HVM qubes: enabled by default as a PV64 Linux stub domain (`type="stubdom-linux"`, `qubes-core-admin/templates/libvirt/xen.xml:195-200`, `linux-stubdom` feature defaults to `True`); guest cannot change.
  - `CONFIG_DOMU_MAX_ORDER` (`9`) vs `CONFIG_PAGEALLOC_MAX_ORDER` (`18`): compiled into Xen (`xen/arch/x86/include/asm/config.h:17-18`), adjustable only via Xen boot command line `memop-max-order=` (`xen/common/memory.c:85`, not set by Qubes); guest cannot change.
  - `CONFIG_XSM`: unset in Qubes `xen/.config` (`xen/include/xsm/dummy.h` used); guest cannot change.
  - Non-passthrough HVM qubes: standard for Windows qubes, standalone HVM ISO qubes, and any qube with `virt_mode=hvm` and no PCI devices (`qubes-core-admin/qubes/vm/qubesvm.py:177-186`); guest cannot change its own `virt_mode`.

- **Ratings:**
  - `defect: high` — `XENMEM_set_pod_target` requires `XSM_PRIV`, whereas `XENMEMF_populate_on_demand` in `do_memory_op` requires only `XSM_TARGET` while exempting the caller from `max_order(curr_d)` up to `MAX_ORDER` (`18`) and running an unpreempted `chunk_order = 0` loop on odd GFNs.
  - `trigger under Qubes defaults: medium` — Directly triggerable by a compromised PV64 stub domain of any HVM qube that has no PCI passthrough devices attached (blocked with `-ENOTEMPTY` on `sys-net` / `sys-usb` when PCI devices are attached).

---

## LEAD X44-0133-03 | xen/common/memory.c:2112 | check_get_page_from_gfn returns -EPERM for p2m_mmio_direct, hitting ASSERT_UNREACHABLE() in get_paged_frame and hvmemul_acquire_page on debug builds

- **Path from attacker to line:**
  - **Path A (Grant Table):** Driver domain (`sys-net` / `sys-usb`) or any HVM qube (using its Intel APIC access page GFN `0xfee00`, mapped as `p2m_mmio_direct`) invokes `__HYPERVISOR_grant_table_op(GNTTABOP_copy, ...)` (or offers a grant reference mapped/copied by a peer) -> `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:41-64`) -> `do_grant_table_op()` -> `gnttab_copy()` (`xen/common/grant_table.c:3030`) or `map_grant_ref()` (`xen/common/grant_table.c:1120`) -> `get_paged_frame()` (`xen/common/grant_table.c:505`) -> `check_get_page_from_gfn()` (`xen/common/memory.c:2078, 2107-2113`) returns `-EPERM` -> `get_paged_frame()` hits `default: ASSERT_UNREACHABLE();` (`xen/common/grant_table.c:514-515`).
  - **Path B (HVM Emulator):** HVM qube or HVM driver domain executes an emulated MMIO string instruction (`MOVS`/`STOS`/`INS`/`OUTS`) between an emulated MMIO address and a guest physical address backed by `p2m_mmio_direct` (PCI BAR or APIC access page) -> VM exit -> `hvm_emulate_one()` -> `hvmemul_linear_mmio_access()` / `hvmemul_phys_mmio_access()` (`xen/arch/x86/hvm/emulate.c:541, 563`) -> `hvmemul_acquire_page()` (`xen/arch/x86/hvm/emulate.c:496`) -> `check_get_page_from_gfn()` (`xen/common/memory.c:2078, 2107-2113`) returns `-EPERM` -> `hvmemul_acquire_page()` hits `default: ASSERT_UNREACHABLE();` (`xen/arch/x86/hvm/emulate.c:505-506`).

- **What the attacker controls and what goes wrong:**
  The guest supplies a GFN (either in a grant entry / `GNTTABOP_copy` source/dest GFN, or as the memory operand GPA of an emulated MMIO string instruction) whose P2M type in `d` is `p2m_mmio_direct`:
  ```c
  /* xen/common/memory.c:2106-2118 */
  #ifdef CONFIG_X86
      if ( p2mt == p2m_mmio_direct )
      {
          if ( page )
              put_page(page);

          return -EPERM;
      }
  #endif

      if ( !page )
          return -EINVAL;
  ```
  Both `get_paged_frame()` and `hvmemul_acquire_page()` assume `check_get_page_from_gfn()` can only fail with `-EAGAIN` or `-EINVAL`:
  ```c
  /* xen/common/grant_table.c:505-520 */
      rc = check_get_page_from_gfn(rd, _gfn(gfn), readonly, &p2mt, page);
      switch ( rc )
      {
      case 0:
          break;
      case -EAGAIN:
          return GNTST_eagain;
      default:
          ASSERT_UNREACHABLE();
          /* Fallthrough */
      case -EINVAL:
          return GNTST_bad_page;
      }
  ```
  ```c
  /* xen/arch/x86/hvm/emulate.c:496-510 */
      switch ( check_get_page_from_gfn(curr_d, _gfn(gmfn), false, &p2mt,
                                       page) )
      {
      case 0:
          break;
      case -EAGAIN:
          return X86EMUL_RETRY;
      default:
          ASSERT_UNREACHABLE();
          fallthrough;
      case -EINVAL:
          return X86EMUL_UNHANDLEABLE;
      }
  ```
  Consequences:
  1. (`shown`) **Hypervisor `ASSERT_UNREACHABLE()` panic in debug builds (`CONFIG_DEBUG=y`):** On any Xen build with `CONFIG_DEBUG=y`, `-EPERM` enters `default:` and calls `assert_failed("unreachable")` (`xen/include/xen/bug.h:143`), panicking the host hypervisor.
  2. (`shown`) **Safe fallthrough in Qubes release builds (`# CONFIG_DEBUG is not set`):** In Qubes' release hypervisor config, `ASSERT_UNREACHABLE()` expands to `do { } while (0)` (`xen/include/xen/bug.h:146`) and falls through to `case -EINVAL:`, returning `GNTST_bad_page` / `X86EMUL_UNHANDLEABLE`.

- **Preconditions under Qubes defaults:**
  - Reachable from any HVM driver domain (`sys-net`, `sys-usb` with `p2m_mmio_direct` PCI BARs) or any Intel HVM qube (via its `p2m_mmio_direct` APIC access page at GFN `0xfee00` when APIC virtualization uses `set_mmio_p2m_entry`).
  - Host crash occurs **only** when running a debug-enabled Xen hypervisor (`CONFIG_DEBUG=y`); the shipped Qubes OS 4.3 and 4.4 `xen.spec.in` release builds have `# CONFIG_DEBUG is not set`.
  - Nothing left unestablished.

- **Decisive observation for a lab test:**
  - On a `CONFIG_DEBUG=y` Xen build, invoke `GNTTABOP_copy` (or an emulated MMIO `MOVS`) referencing a `p2m_mmio_direct` GFN from an HVM domain and observe `Assertion 'unreachable' failed at common/grant_table.c:515` (or `arch/x86/hvm/emulate.c:506`); on the shipped release build (`# CONFIG_DEBUG is not set`), observe clean return `GNTST_bad_page` / `X86EMUL_UNHANDLEABLE` with no crash.

- **Duplicate search:**
  - **Known audit finding (duplicate of `11327-09` / `XKe2e2-xen-03-gnttab-eperm`):** Tracked in `/srv/qubes-lab/tracker/verification/xen-recheck-2026-12-12/11327-09-gnttab-eperm.md`, `/srv/qubes-lab/tracker/proofs/xen__staging-rfc-e2e-2026-12-12/README.md:21`, and `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/XKe2e2-xen-03-gnttab-eperm.json` (which notes both `get_paged_frame` and `hvmemul_acquire_page`, classified as a debug-only non-security bug). Recorded here per chunk ledger completeness rules; no new queue item is needed.
  - **Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen` `dev-qubes` `119f9b8f47`, Xen 4.23-unstable):** Still unfixed (`xen/common/memory.c:2087-2093`, `xen/common/grant_table.c:515`, and `xen/arch/x86/hvm/emulate.c:506` are unchanged).
  - **`xsa-history.tsv`:** Introduced by XSA-378 (`753cb68e6530`, `x86/p2m: guard (in particular) identity mapping entries`), which added the `p2mt == p2m_mmio_direct -> return -EPERM;` check to `check_get_page_from_gfn()` without updating its callers' `switch` statements.

- **Comparison with `r43`:**
  - `r43` has identical code at `/srv/lanes/xenwave/trees/r43/xen/common/memory.c:1950-1957`, `/srv/lanes/xenwave/trees/r43/xen/common/grant_table.c:505-520`, and `/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/emulate.c:496-510`.

- **Variants (`xenidx.py similar` and `query`):**
  - Ran `xenidx.py similar r44:xen/common/memory.c:check_get_page_from_gfn -k 15` and `xenidx.py query --tree r44 "switch on check_get_page_from_gfn return value with ASSERT_UNREACHABLE in default" -k 15`, and inspected all 6 callers of `check_get_page_from_gfn`:
    - `get_paged_frame` (`xen/common/grant_table.c:505-520`): **affected** (`default: ASSERT_UNREACHABLE();`).
    - `hvmemul_acquire_page` (`xen/arch/x86/hvm/emulate.c:496-510`): **affected** (`default: ASSERT_UNREACHABLE();`).
    - `_hvm_map_guest_frame` (`xen/arch/x86/hvm/hvm.c:2714-2715`): unaffected (`if ( check_get_page_from_gfn(...) ) return NULL;`).
    - `altp2m_vcpu_enable_ve` (`xen/arch/x86/mm/altp2m.c:69-71`): unaffected (`rc = check_get_page_from_gfn(...); if ( rc ) return rc;`).
    - `map_guest_area` (`xen/common/domain.c:1875-1877`): unaffected (`rc = check_get_page_from_gfn(...); if ( rc ) return rc;`).
    - `prepare_ring_for_helper` (`xen/common/memory.c:2133-2135`): unaffected (`rc = check_get_page_from_gfn(...); if ( rc ) return (rc == -EAGAIN) ? -ENOENT : rc;`).
    - Also checked similar helpers `map_domain_gfn` (`xen/arch/x86/mm/guest_walk.c:534-577`), `hvm_translate_get_page` (`xen/arch/x86/hvm/hvm.c:3247-3322`), and `map_guest_page` (`xen/common/event_fifo.c:423-444`): all call `get_page_from_gfn` / `p2m_get_page_from_gfn` directly and return `NULL` / `HVMTRANS_bad_gfn_to_mfn` / `-EINVAL` on `!page` without `ASSERT_UNREACHABLE()`.

- **Qubes defaults for optional features/modes/parameters:**
  - `CONFIG_DEBUG`: `# CONFIG_DEBUG is not set` in Qubes `xen/.config` (built via `make EFI_VENDOR=qubes prefix=/usr xen` in `qubes-vmm-xen/xen.spec.in`; guest cannot change).
  - `CONFIG_GRANT_TABLE` and `CONFIG_HVM`: both `y` in Qubes `xen/.config`; guest cannot change.
  - Driver domains (`sys-net`, `sys-usb`): run with `virt_mode=hvm` by default when PCI devices are assigned (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`); guest cannot change.

- **Ratings:**
  - `defect: high` — XSA-378 (`753cb68e6530`) added `return -EPERM;` to `check_get_page_from_gfn()`, directly contradicting the `ASSERT_UNREACHABLE()` `default:` branches in two of its six callers (`get_paged_frame` and `hvmemul_acquire_page`).
  - `trigger under Qubes defaults: low` — Any HVM qube or driver domain reaches the `-EPERM` return path under Qubes defaults, but Qubes ships a release hypervisor (`# CONFIG_DEBUG is not set`) in which `ASSERT_UNREACHABLE()` is compiled out and falls through safely to `-EINVAL`, so no panic occurs unless a debug Xen build is booted.
