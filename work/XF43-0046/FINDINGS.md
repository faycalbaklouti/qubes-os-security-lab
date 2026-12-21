# Findings: X43-0046 (`xen/common/memory.c:1-1394`, tree `r43`)

All leads below are from defensive source review of `/srv/lanes/xenwave/trees/r43/xen/common/memory.c:1-1394` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9, including Qubes patches `0507-xsa535-1.patch` and `0511-xsa537.patch`).

---

## LEAD X43-0046-01 | xen/common/memory.c:144 | increase_reservation skips extent_list for translated guests while compat_memory_op reads uninitialized xlat data and hits BUG_ON

- **Path from caller to line:**
  1. `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:101-172`): any HVM or PVH vCPU invoking a hypercall in non-64-bit mode (`mode` 4, 2, or 0) at CPL 0 sets `curr->hcall_compat = true` and dispatches via `call_handlers_hvm32()`.
  2. `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-37`): sees `current->hcall_compat == true` and calls `compat_memory_op(cmd, arg)` (`:35`).
  3. `compat_memory_op()` (`xen/common/compat/memory.c:96-155`): handles `XENMEM_increase_reservation`, sets `nat.rsrv->extent_start` to `space - start_extent` (`COMPAT_ARG_XLAT_VIRT_BASE + 32`), skips initializing `space` because `op == XENMEM_increase_reservation` (`:122`), and calls `do_memory_op(cmd, nat.hnd)` (`:481`).
  4. `do_memory_op()` (`xen/common/memory.c:1407-1461`): copies `reservation` from xlat space, checks `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` (`:1438`), and calls `increase_reservation(&args)` (`:1453`).
  5. `increase_reservation()` (`xen/common/memory.c:111-156`): allocates pages (`:133`), skips writing `a->extent_list` when `paging_mode_translate(d)` is true (`:144-151`), and sets `a->nr_done = i` (`:155`).
  6. Back in `compat_memory_op()` (`xen/common/compat/memory.c:505-518`): loops `start_extent < end_extent`, reads unwritten `nat.rsrv->extent_start.p[start_extent]`, executes `BUG_ON(pfn != nat.rsrv->extent_start.p[start_extent])` (`:516`), and copies `pfn` to the guest (`:517`).

- **Controlled values and code defect:**
  The guest supplies a 32-bit `struct compat_memory_reservation` with `domid = DOMID_SELF`, a non-NULL `extent_start`, `nr_extents >= 1`, `extent_order = 0`, and `mem_flags = 0`, plus any prior 32-bit compat hypercall (such as a zero-extent `XENMEM_exchange` at `compat/memory.c:206-229`) that writes a 64-bit pointer into `COMPAT_ARG_XLAT_VIRT_BASE + 32` (`offsetof(struct xen_memory_exchange, out.extent_start) == 32 == sizeof(struct xen_memory_reservation)`).

  ```c
  /* xen/common/memory.c:143-151 */
          /* Inform the domain of the new page's machine address. */
          if ( !paging_mode_translate(d) &&
               !guest_handle_is_null(a->extent_list) )
          {
              mfn_t mfn = page_to_mfn(page);

              if ( unlikely(__copy_mfn_to_guest_offset(a->extent_list, i, mfn)) )
                  goto out;
          }
  ```

  ```c
  /* xen/common/compat/memory.c:119-125 */
                  if ( !compat_handle_is_null((_s_)->extent_start) ) \
                  { \
                      set_xen_guest_handle((_d_)->extent_start, space - start_extent); \
                      if ( op != XENMEM_increase_reservation ) \
                      { \
  ```

  ```c
  /* xen/common/compat/memory.c:505-518 */
          case XENMEM_increase_reservation:
          case XENMEM_decrease_reservation:
          case XENMEM_populate_physmap:
              end_extent = split >= 0 ? rc : cmd >> MEMOP_EXTENT_SHIFT;
              if ( (op != XENMEM_decrease_reservation) &&
                   !guest_handle_is_null(nat.rsrv->extent_start) )
              {
                  for ( ; start_extent < end_extent; ++start_extent )
                  {
                      compat_pfn_t pfn = nat.rsrv->extent_start.p[start_extent];

                      BUG_ON(pfn != nat.rsrv->extent_start.p[start_extent]);
                      if ( __copy_to_compat_offset(cmp.rsrv.extent_start,
                                                   start_extent, &pfn, 1) )
  ```

  Consequences:
  - `shown`: When `COMPAT_ARG_XLAT_VIRT_BASE + 32` holds any stale 64-bit value with non-zero upper 32 bits (for example `COMPAT_ARG_XLAT_VIRT_BASE + 72` in `PML4_ADDR(4)` = `0x0000020080000048`, written by a preceding zero-extent compat `XENMEM_exchange`), truncating to 32-bit `compat_pfn_t` makes `pfn != nat.rsrv->extent_start.p[start_extent]` true and triggers `BUG_ON()` (`compat/memory.c:516`), which is active in release builds (`xen/include/xen/bug.h:130`), causing a host hypervisor crash.
  - `shown`: When the upper 32 bits of the unwritten `COMPAT_ARG_XLAT` slot happen to be zero, `__copy_to_compat_offset()` (`compat/memory.c:517`) copies stale per-vCPU `COMPAT_ARG_XLAT` bytes back into the guest's `extent_start` buffer.

- **Preconditions under Qubes defaults:**
  - Any HVM or PVH qube (default AppVMs are PVH; driver domains and HVM qubes are HVM) with kernel code able to invoke a hypercall in 32-bit mode at CPL 0.
  - `CONFIG_COMPAT=y` and `CONFIG_HVM=y` are enabled in Qubes `r43/xen/.config`.
  - `d->tot_pages < d->max_pages` so `alloc_domheap_pages(d, 0, 0)` succeeds; default non-PCI qubes have `maxmem > memory` (`qubes-core-admin/templates/libvirt/xen.xml:10-19`), and even fixed-memory qubes can free one page first with `XENMEM_decrease_reservation`.
  - Dummy XSM policy (`# CONFIG_XSM is not set`): `xsm_memory_adjust_reservation(XSM_TARGET, d, d)` permits `DOMID_SELF`.
  - Could not establish: none; all conditions are verified in source and config.

- **Decisive observation for a lab test:**
  From a default PVH or HVM qube on Qubes OS 4.3 (`xen-hypervisor-4.19.6-9`), issue a zero-extent 32-bit compat `XENMEM_exchange` hypercall followed by a 1-extent 32-bit compat `XENMEM_increase_reservation` hypercall with a non-NULL `extent_start` handle (after ensuring at least 1 page of headroom below `max_pages`). Observe whether Xen panics on serial console with `Xen BUG at common/compat/memory.c:516`.

- **Duplicate search:**
  - `xsa-history.tsv`: does not yet list XSA-550 for `xen/common/memory.c` (XSA-550 touched `xen/common/compat/memory.c`).
  - Upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`, `dev-qubes` 2026-11-22): `git blame -L 503,525 xen/common/compat/memory.c` shows `compat/memory.c:509-516` unchanged since `6c6d249dd5c` (2008) / `b8a7efe8528` (2007).
  - Tracker `/srv/qubes-lab/tracker`: **known duplicate of XSA-550** (2026-12-11, CVE-2026-142567, upstream staging `5bbc5247c3`, stable-4.19 `272fc1e923`, stable-4.22 `ef846c1186`; tracker items `11327-03`, `work/XV-014/VERIFY.md:11`, `work/EXP-U24-ver/.../xsa-table-549.md:550`). Crucially, XSA-550 is **still absent from `r43` (4.19.6-9)** and `r44` (4.22.0-1).

- **Comparison with `r44`:**
  Same vulnerable code in both `r44/xen/common/memory.c:148-155` and `r44/xen/common/compat/memory.c:122,509-518` (XSA-550 not applied).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/memory.c:increase_reservation`: checked `decrease_reservation` (does not copy out in `compat_memory_op:509`), `populate_physmap` (`compat_memory_op:122-135` initializes `*space` from zero-extended 32-bit `compat_pfn_t`, so upper 32 bits remain zero even when `populate_physmap` skips write-back), `do_memory_op`, `alloc_domheap_pages`, `pvh_populate_memory_range` (no compat mismatch).
  - `xenidx.py query --tree r43 "compat hypercall copies uninitialized xlat buffer back to translated guest hitting BUG_ON"`: checked `compat_memory_op` (`XENMEM_exchange` initializes `*space` for both `in` and `out` at `:215`; `XENMEM_acquire_resource` checks `!paging_mode_translate(currd)` at `:652` before copying out), `setup_compat_arg_xlat` (confirms HVM/PVH vCPUs allocate xlat area at `hvm.c:1620`), `hypercall_xlat_continuation`. No other `compat_memory_op` sub-op skips both input initialization and `!paging_mode_translate()` gating on copy-out.

- **Optional features / modes / parameters:**
  - `CONFIG_COMPAT`: `y` in Qubes `r43/xen/.config` (build-time; guest cannot disable).
  - HVM/PVH `virt_mode`: default `pvh` for AppVMs (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`), `hvm` for PCI/HVM qubes; guest kernel can enter 32-bit compatibility mode at CPL 0 without host changes.
  - `maxmem > memory`: default for non-PCI VMs (`qubes-core-admin/templates/libvirt/xen.xml:10-19`, `qubesvm.py:291-308`); guest can also free a page via `XENMEM_decrease_reservation` to create headroom.

- **Ratings:**
  - `defect: high` — Unconditional release-build `BUG_ON()` host crash caused by reading unwritten per-vCPU xlat memory when `increase_reservation()` skips output for translated domains (confirmed upstream as XSA-550).
  - `trigger under Qubes defaults: high` — Reachable from any default PVH or HVM qube on shipped Qubes OS 4.3 (`r43` 4.19.6-9 lacks XSA-550).

---

## LEAD X43-0046-02 | xen/common/memory.c:171 | populate_physmap permits stub domains to invoke PoD at MAX_ORDER without control-domain check, running 262144 unpreempted P2M updates

- **Path from caller to line:**
  1. PV64 stub domain (`curr_d->target == d`, where `d` is its HVM qube) invokes `HYPERVISOR_memory_op(XENMEM_populate_physmap, &reservation)`.
  2. `do_memory_op()` (`xen/common/memory.c:1409-1461`): sets `args.memflags |= MEMF_populate_on_demand` when `reservation.mem_flags & XENMEMF_populate_on_demand` (`:1434-1436`); `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` (`:1438`) succeeds via `xsm_default_action(XSM_TARGET)` because `curr_d->target == d`; calls `populate_physmap(&args)` (`:1459`).
  3. `populate_physmap()` (`xen/common/memory.c:171-173`): exempts `MEMF_populate_on_demand` from `max_order(curr_d)` (9) and permits `a->extent_order` up to `MAX_ORDER` (18 = 262,144 pages).
  4. `populate_physmap()` (`xen/common/memory.c:209-219`): checks only `if ( d == curr_d ) goto out;` (`:212`) and calls `guest_physmap_mark_populate_on_demand(d, gpfn, a->extent_order)` (`:216`).
  5. `guest_physmap_mark_populate_on_demand()` (`xen/arch/x86/mm/p2m-pod.c:1396-1417`): computes `chunk_order = ffsl(gfn | left) - 1` once before the loop and runs `mark_populate_on_demand(d, gfn, chunk_order)` in a non-preemptible loop until `left == 0`.

- **Controlled values and code defect:**
  The stub domain controls `reservation.domid = target_hvm_domid`, `reservation.mem_flags = XENMEMF_populate_on_demand`, `reservation.extent_order = MAX_ORDER` (18), and each `gpfn` in `reservation.extent_start`.

  ```c
  /* xen/common/memory.c:171-173 */
      if ( a->extent_order > (a->memflags & MEMF_populate_on_demand ? MAX_ORDER :
                              max_order(curr_d)) )
          return;
  ```

  ```c
  /* xen/common/memory.c:209-219 */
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
  /* xen/arch/x86/mm/p2m-pod.c:1399-1414 */
      unsigned long left = 1UL << order;
      unsigned int chunk_order = ffsl(gfn | left) - 1;
      int rc;
      ...
      if ( has_arch_pdevs(d) || cache_flush_permitted(d) )
          return -ENOTEMPTY;

      do {
          rc = mark_populate_on_demand(d, gfn, chunk_order);

          left -= 1UL << chunk_order;
          gfn += 1UL << chunk_order;
      } while ( !rc && left );
  ```

  Consequences:
  - `shown`: `populate_physmap()` lacks a control-domain check for `MEMF_populate_on_demand`, letting a PV64 stub domain (`d != curr_d`) mark PoD entries on a non-passthrough HVM qube (`!has_arch_pdevs(d) && !cache_flush_permitted(d)`) and bypass `max_order(curr_d)` (9) up to `MAX_ORDER` (18).
  - `shown`: Passing `extent_order = 18` (`left = 262,144`) with an odd `gpfn` fixes `chunk_order = 0` for the entire `do ... while` loop in `guest_physmap_mark_populate_on_demand()`, running 262,144 consecutive `mark_populate_on_demand(d, gfn, 0)` calls inside a single extent with zero preemption checks (each acquiring `gfn_lock`, walking EPT twice, acquiring `pod_lock`, updating EPT, and calling `ioreq_request_mapcache_invalidate(d)`).
  - `inferred`: Repeating this call over an already-PoD-marked 1 GiB range (where `p2m_is_pod(ot)` is permitted by `mark_populate_on_demand` at `p2m-pod.c:1342` and no further HAP pool pages are consumed once L1 tables exist, requiring 512 L1 tables = 2 MiB of HAP pool) can monopolize a host pCPU for long unpreemptible windows, risking host soft lockup or watchdog reset.

- **Preconditions under Qubes defaults:**
  - Attacker controls a compromised PV64 stub domain (`stubdom-linux`) of an HVM qube that has **no** PCI passthrough devices (`!has_arch_pdevs(d) && !cache_flush_permitted(d)`), such as a standard HVM AppVM or Windows/Standalone HVM qube.
  - Note: PCI driver domains (`sys-net`, `sys-usb`) have `has_arch_pdevs(d) == true`, so `guest_physmap_mark_populate_on_demand()` rejects them at `p2m-pod.c:1406` (`-ENOTEMPTY`).
  - Dummy XSM policy permits `XSM_TARGET` from stubdom to target HVM domain.
  - Could not establish: exact wall-clock latency of 262,144 iterations on target hardware (depends on CPU speed and whether HAP pool size on a default HVM qube is >= 2 MiB; default 400 MiB HVM qube may have < 2 MiB HAP pool while >= 2 GiB HVM qubes have >= 2 MiB).

- **Decisive observation for a lab test:**
  From a PV64 stub domain of a non-passthrough HVM qube (>= 2 GiB RAM), invoke `XENMEM_populate_physmap` on the target HVM domid with `XENMEMF_populate_on_demand`, `extent_order = 18`, `nr_extents = 1`, and an odd unused `gpfn`. Observe the call returning `1` (succeeding rather than `-EPERM`) and measure the unpreempted hypercall duration / `p2m->pod.entry_count` increase (262,144 entries).

- **Duplicate search:**
  - `xsa-history.tsv`: XSA-31 (`8f5a6d979097`) and XSA-158 (`4a578b316eb9`) tightened `max_order` in memops, and XSA-246/247/388/453/507 addressed other PoD issues, but `populate_physmap:171-172, 212` was left with only `d == curr_d`.
  - Upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git blame -L 270,280 xen/common/memory.c` shows `if ( d == curr_d )` unchanged since `2a99aa99fc8` (2016) / `72a901d7a04` (2018).
  - Tracker `/srv/qubes-lab/tracker`: matches existing leads `work/XF44-0132/FINDINGS.md` (`X44-0132-02`), `work/XF44-0133/FINDINGS.md` (`X44-0133-02`), and `EXP-U4-04` (`work/XV-014/VARIANTS.md:37`).

- **Comparison with `r44`:**
  Same code in `r44/xen/common/memory.c:242-244, 280-290` and `r44/xen/arch/x86/mm/p2m-pod.c:1395-1416` (`cache_flush_permitted` renamed to `has_arch_io_resources`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/memory.c:populate_physmap`: checked `guest_physmap_mark_populate_on_demand` (`p2m-pod.c:1396-1417`, same unpreemptible loop), `guest_physmap_add_page`, `xenmem_add_to_physmap` (bounded to 16 pages with preemption).
  - `xenidx.py query --tree r43 "populate on demand allows MAX_ORDER without control domain check for stub domain"`: checked `max_order` (`memory.c:83-99`), `mark_populate_on_demand` (`p2m-pod.c:1321-1393`, also iterates up to `1UL << 18` under `gfn_lock` when `order = 18` covers 4K entries), `p2m_pod_demand_populate` (has `POD_SWEEP_LIMIT` and `hypercall_preempt_check`). Also checked `XENMEM_set_pod_target` (`arch/x86/mm.c:4938`) which properly requires `XSM_PRIV`.

- **Optional features / modes / parameters:**
  - Non-passthrough HVM qube with `linux-stubdom`: enabled whenever a qube has `virt_mode == 'hvm'` (`qubes-core-admin/templates/libvirt/xen.xml:187-226`; default for Windows/Standalone HVM qubes, though default Linux AppVMs use `pvh` without a stubdom). Guest cannot switch itself from PVH to HVM.
  - `CONFIG_HVM=y`: enabled in Qubes `r43/xen/.config` (always compiles PoD).

- **Ratings:**
  - `defect: high` — Missing control-domain check and `max_order` bypass on `MEMF_populate_on_demand` directly allows 262,144 unpreemptible P2M/PoD/ioreq operations per extent from an untrusted stub domain.
  - `trigger under Qubes defaults: medium` — Reaches `guest_physmap_mark_populate_on_demand()` from any non-passthrough HVM qube's stub domain (blocked for PCI driver domains like `sys-net`/`sys-usb` by `has_arch_pdevs(d)`, and not applicable to default PVH AppVMs which have no stub domain).

---

## LEAD X43-0046-03 | xen/common/memory.c:1079 | XENMEM_reserved_device_memory_map lacks XSM or privilege check, exposing host RMRR/IVMD ranges and unpreempted AMD BDF walk to any qube

- **Path from caller to line:**
  1. Any unprivileged HVM, PVH, or PV64 qube invokes `HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, &map)` (either 64-bit `do_memory_op` or 32-bit `compat_memory_op`).
  2. `do_memory_op()` (`xen/common/memory.c:1838-1863`) (or `compat_memory_op()` at `xen/common/compat/memory.c:382-407`): checks only `start_extent == 0`, `guest_handle_okay`, and `flags & ~XENMEM_RDM_ALL`, with **no** `xsm_*`, `is_control_domain`, or `is_hardware_domain` check, then calls `iommu_get_reserved_device_memory(get_reserved_device_memory, &grdm)` (`:1853`).
  3. `iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/iommu.c:677-689`): checks `iommu_enabled` and calls either `intel_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/vtd/dmar.c:1155-1181`) or `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:708-782`).
  4. The IOMMU implementation invokes callback `get_reserved_device_memory()` (`xen/common/memory.c:1079-1106`), which copies host physical `start_pfn` and `nr_pages` ranges to the caller's buffer.

- **Controlled values and code defect:**
  Any unprivileged guest supplies `grdm.map.flags` (`0` or `XENMEM_RDM_ALL`), `grdm.map.dev.pci` (`seg`, `bus`, `devfn`), `grdm.map.nr_entries`, and `grdm.map.buffer`.

  ```c
  /* xen/common/memory.c:1079-1106 */
  static int cf_check get_reserved_device_memory(
      xen_pfn_t start, xen_ulong_t nr, u32 id, void *ctxt)
  {
      struct get_reserved_device_memory *grdm = ctxt;
      uint32_t sbdf = PCI_SBDF(grdm->map.dev.pci.seg, grdm->map.dev.pci.bus,
                               grdm->map.dev.pci.devfn).sbdf;

      if ( !(grdm->map.flags & XENMEM_RDM_ALL) && (sbdf != id) )
          return 0;
      ...
      if ( grdm->used_entries < grdm->map.nr_entries )
      {
          struct xen_reserved_device_memory rdm = {
              .start_pfn = start, .nr_pages = nr
          };

          if ( __copy_to_guest_offset(grdm->map.buffer, grdm->used_entries,
                                      &rdm, 1) )
              return -EFAULT;
      }

      ++grdm->used_entries;

      return 1;
  }
  ```

  ```c
  /* xen/common/memory.c:1838-1855 */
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

  Consequences:
  - `shown`: Although `XENMEM_reserved_device_memory_map` is defined inside `#if defined(__XEN__) || defined(__XEN_TOOLS__)` (`xen/include/public/memory.h:571-605`) for toolstack use only (`tools/libs/ctrl/xc_domain.c:797`), any unprivileged qube can call it and retrieve all host ACPI DMAR RMRR (Intel VT-d) or IVRS IVMD (AMD-Vi) host physical address ranges (`start_pfn`, `nr_pages`) using `XENMEM_RDM_ALL`, and can probe arbitrary host PCI SBDFs (`flags = 0`) to discover which host PCI devices have reserved regions.
  - `shown`: On AMD IOMMU hosts, every call runs `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:716-736`), looping `for ( bdf = 0; bdf < ivrs_bdf_entries; ++bdf )` (up to 65,536 iterations) without any preemption check and taking/releasing the global `pcidevs_lock()` on every BDF lacking a cached `iommu` pointer.
  - `inferred`: Repeated calls from an unprivileged qube on AMD hosts can contend the global `pcidevs_lock()` and consume unpreempted hypervisor CPU time.

- **Preconditions under Qubes defaults:**
  - Any unprivileged HVM, PVH, or PV64 qube.
  - `CONFIG_HAS_PASSTHROUGH=y` (set in `r43/xen/.config`) and `iommu_enabled == true` (default and required on Qubes OS hardware).
  - Dummy XSM policy (no XSM hook is called anyway).
  - Could not establish: exact `ivrs_bdf_entries` count on specific AMD Qubes hardware (determined by host ACPI IVRS table, up to 65,536).

- **Decisive observation for a lab test:**
  From an unprivileged default PVH AppVM with no PCI devices assigned, invoke `HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, &map)` with `flags = XENMEM_RDM_ALL`. Observe that instead of returning `-EPERM`/`-EACCES`, Xen returns `0` (or `-ENOBUFS` with `nr_entries > 0`) and populates `map.buffer` with the host's RMRR/IVMD physical frame numbers matching dom0's ACPI tables; on an AMD-Vi host, also measure hypercall duration across `ivrs_bdf_entries`.

- **Duplicate search:**
  - `xsa-history.tsv`: no XSA recorded for `XENMEM_reserved_device_memory_map`.
  - Upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git blame -L 1973,2001 xen/common/memory.c` shows the handler has had no privilege check since introduction in `95684381132` (2015-07-22).
  - Tracker `/srv/qubes-lab/tracker`: matches existing leads `work/XF44-0132/FINDINGS.md` (`X44-0132-08`), `work/XF44-0133/FINDINGS.md` (`X44-0133-01`), and `work/XV-014/VERIFY.md:135,224,234` (plus related IOMMU-side leads `X44-0157-02`, `X44-0159-02`, `X44-0162-01`, `X44-0162-02`).

- **Comparison with `r44`:**
  Identical code in `r44/xen/common/memory.c:1227-1254, 1995-2020` and `r44/xen/common/compat/memory.c:27-54, 382-407`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/memory.c:get_reserved_device_memory`: hit `xen/common/compat/memory.c:get_reserved_device_memory` (same missing privilege check in `compat_memory_op:382-407`, plus missing `if ( !nr ) return 1;` guard present in native `memory.c:1089`), `intel_iommu_get_reserved_device_memory` (`vtd/dmar.c:1155`), `amd_iommu_get_reserved_device_memory` (`amd/iommu_map.c:708`, unpreempted `ivrs_bdf_entries` + `pcidevs_lock` loop), `iommu_get_reserved_device_memory` (`iommu.c:677`, no privilege check).
  - `xenidx.py query --tree r43 "iommu reserved device memory map hypercall without xsm permission check"`: returned the same five functions above plus `iommu_get_extra_reserved_device_memory` (init/passthrough internal) and `xsm_iomem_mapping_vpci`. Other toolstack-only `XENMEM_*` ops (`XENMEM_claim_pages` at `memory.c:1671`, `XENMEM_machine_memory_map`, `XENMEM_set_pod_target`) properly enforce `XSM_PRIV`.

- **Optional features / modes / parameters:**
  - `CONFIG_HAS_PASSTHROUGH`: `y` in Qubes `r43/xen/.config` (build-time; guest cannot change).
  - `iommu_enabled`: enabled by default on Qubes OS hardware (`qubes-vmm-xen` / Xen default when VT-d/AMD-Vi present; guest cannot change).

- **Ratings:**
  - `defect: medium` — Toolstack-only hypercall completely omits XSM/privilege authorization, leaking host physical RMRR/IVMD ranges and PCI topology and exposing an unpreempted AMD BDF walk.
  - `trigger under Qubes defaults: high` — Every unprivileged qube on default Qubes OS 4.3 reaches this hypercall directly with no special configuration.

---

## LEAD X43-0046-04 | xen/common/memory.c:1326 | acquire_resource maps unlocked unreferenced MFNs via x86 set_foreign_p2m_entry without verifying target domain ownership

- **Path from caller to line:**
  1. A caller with `XSM_DM_PRIV` over target domain `d` (a stub domain with `currd->target == d`, or dom0) invokes `HYPERVISOR_memory_op(XENMEM_acquire_resource, &xmar)`.
  2. `do_memory_op()` (`xen/common/memory.c:1866-1870`) calls `acquire_resource(arg, start_extent)` (`:1248-1394`).
  3. `acquire_resource()` validates `arch_acquire_resource_check(currd)` (`:1257`), locks `d` via `rcu_lock_remote_domain_by_id()` (`:1279`), enforces `xsm_domain_resource_map(XSM_DM_PRIV, d)` (`:1283`), and calls `_acquire_resource(d, xmar.type, xmar.id, xmar.frame, todo, mfn_list)` (`:1326`).
  4. `_acquire_resource()` (`:1227-1246`) calls `acquire_ioreq_server()` (`:1164-1197` -> `ioreq_server_get_frame()` at `xen/common/ioreq.c:791-836`), `gnttab_acquire_resource()` (`xen/common/grant_table.c:4244-4305`), or `acquire_vmtrace_buf()` (`:1199-1220`). Each populates `mfn_list[]` and drops its lock (`d->ioreq_server.lock` or `gt->lock`, or no lock for `vmtrace`) **without taking a page reference (`get_page`)**.
  5. Back in `acquire_resource()` (`:1341-1362`): if `paging_mode_translate(currd)` is true, it copies `gfn_list` from guest memory (`:1351`) and loops calling `set_foreign_p2m_entry(currd, d, gfn_list[i], _mfn(mfn_list[i]))` (`:1356`).
  6. `set_foreign_p2m_entry()` (`xen/arch/x86/mm/p2m.c:1150-1157`) ignores `fd` (`d`) and calls `set_typed_p2m_entry(..., p2m_map_foreign, ...)` -> `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1047-1059`), which calls `page_get_owner_and_reference(mfn_to_page(nfn))` without checking that the owner equals `d`.

- **Controlled values and code defect:**
  The caller controls `xmar.domid`, `xmar.type` (`XENMEM_resource_ioreq_server` or `XENMEM_resource_grant_table` with `id = XENMEM_resource_grant_table_id_status`), `xmar.id`, `xmar.nr_frames` (up to 32 per loop iteration), and `gfn_list[]`, and can concurrently trigger page free via `XEN_DMOP_destroy_ioreq_server` (`ioreq_server_free_mfn()` at `xen/common/ioreq.c:309-324`) or (from target `d`) `GNTTABOP_set_version(1)` (`gnttab_unpopulate_status_frames()` -> `free_xenheap_page()` at `xen/common/grant_table.c:1907`).

  ```c
  /* xen/common/memory.c:1326-1362 */
          rc = _acquire_resource(d, xmar.type, xmar.id, xmar.frame,
                                 todo, mfn_list);
          if ( rc < 0 )
              goto out;
          ...
          if ( !paging_mode_translate(currd) )
          {
              if ( copy_to_guest(xmar.frame_list, mfn_list, done) )
                  rc = -EFAULT;
          }
          else
          {
              xen_pfn_t gfn_list[ARRAY_SIZE(mfn_list)];
              unsigned int i;

              if ( copy_from_guest(gfn_list, xmar.frame_list, done) )
                  rc = -EFAULT;

              for ( i = 0; !rc && i < done; i++ )
              {
                  rc = set_foreign_p2m_entry(currd, d, gfn_list[i],
                                             _mfn(mfn_list[i]));
                  /* rc should be -EIO for any iteration other than the first */
                  if ( rc && i )
                      rc = -EIO;
              }
          }
  ```

  ```c
  /* xen/arch/x86/mm/p2m.c:1150-1157 */
  int set_foreign_p2m_entry(struct domain *d, const struct domain *fd,
                            unsigned long gfn, mfn_t mfn)
  {
      ASSERT(arch_acquire_resource_check(d));

      return set_typed_p2m_entry(d, gfn, mfn, PAGE_ORDER_4K, p2m_map_foreign,
                                 p2m_get_hostp2m(d)->default_access);
  }
  ```

  ```c
  /* xen/arch/x86/include/asm/p2m.h:1047-1059 */
      case p2m_map_foreign:
          if ( !mfn_valid(nfn) || p2m != p2m_get_hostp2m(p2m->domain) )
          {
              ASSERT_UNREACHABLE();
              return -EINVAL;
          }

          if ( !page_get_owner_and_reference(mfn_to_page(nfn)) )
              return -EBUSY;

          p2m->nr_foreign++;

          break;
  ```

  Consequences:
  - `shown`: Because `_acquire_resource()` drops its lock without taking page references on `mfn_list[]`, a concurrent `XEN_DMOP_destroy_ioreq_server` (for `XENMEM_resource_ioreq_server`) or `GNTTABOP_set_version(1)` (for `XENMEM_resource_grant_table_id_status`) frees those MFNs back to the shared x86_64 page allocator (`free_heap_pages()` at `xen/common/page_alloc.c:2315, 2569`). If another domain (dom0 or a third-party qube) allocates one of those MFNs before `set_foreign_p2m_entry()` runs at line `1356`, `p2m_entry_modify()` succeeds (`page_get_owner_and_reference()` returns the new owner, non-NULL) and installs a live read-write `p2m_map_foreign` EPT mapping in `currd` pointing to the third-party domain's physical page.
  - `shown`: In `acquire_vmtrace_buf()` (`xen/common/memory.c:1210-1214`), `v->vmtrace.pg` is also read twice without locking or `READ_ONCE`, racing with `vmtrace_free_buffer()` (`xen/common/domain.c:145`) during domain teardown (only when `d->vmtrace_size != 0`).
  - `inferred`: For a PVH/HVM stub domain (with `paging_mode_translate(currd) == true` and >= 2 vCPUs, or cooperating with its HVM target on grant status frames), winning the race yields arbitrary read/write access to whichever third-party domain or dom0 reallocated the freed page.

- **Preconditions under Qubes defaults:**
  - Requires `paging_mode_translate(currd) == true` AND `xsm_domain_resource_map(XSM_DM_PRIV, d) == 0` (i.e., a **PVH or HVM stub domain** targeting `d`, or **PVH dom0** raced by a target domU switching grant table v2 -> v1).
  - Under **stock Qubes OS 4.3 defaults**, both `stubdom-linux` and `dom0` are **PV64** (`!paging_mode_translate(currd)`), taking the `copy_to_guest()` branch at line `1343`; when a PV64 stubdom later maps those MFNs via `do_mmu_update()`, `get_page_from_l1e()` checks `owner == target_domain`, preventing cross-domain access.
  - `d->vmtrace_size == 0` under Qubes defaults.
  - Could not establish: whether any Qubes 4.3 optional configuration or experimental PVH stubdom / PVH dom0 deployment enables `paging_mode_translate(currd)` on stubdom or dom0.

- **Decisive observation for a lab test:**
  On a Xen configuration with a translated (`paging_mode_translate`) `XSM_DM_PRIV` caller (PVH stub domain or PVH dom0) and a second domain allocating pages, race `XENMEM_acquire_resource(d, XENMEM_resource_ioreq_server)` against `XEN_DMOP_destroy_ioreq_server(d, id)` (or `XENMEM_resource_grant_table_id_status` against `GNTTABOP_set_version(1)`). Observe `set_foreign_p2m_entry()` succeeding and installing a `p2m_map_foreign` EPT entry whose backing `page_get_owner(mfn_to_page(mfn))` is a third-party domain distinct from `d`.

- **Duplicate search:**
  - `xsa-history.tsv`: XSA-276 (`7c7f7e8fba01`) and XSA-334 (`42317dede5be`) touched `acquire_resource()`; XSA-486 fixed a similar grant-status race in `gnttab_map_frame_begin()` (`grant_table.c:4340`), but did not fix `gnttab_acquire_resource()`, `acquire_ioreq_server()`, or x86 `set_foreign_p2m_entry()`.
  - Upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git blame` on `xen/common/memory.c:1460-1495` (`34cc2e5f8db`, `6fe64b150ce`, 2020) and `xen/arch/x86/mm/p2m.c:1175-1182` (`4922caf1de5`, 2021) confirms the code is unchanged.
  - Tracker `/srv/qubes-lab/tracker`: matches existing leads `work/XF44-0132/FINDINGS.md` (`X44-0132-09`), `work/XV-014/VERIFY.md:228`, and `work/XV-011/VERIFY.md:132` (`X44-0099-02`).

- **Comparison with `r44`:**
  Same vulnerable code in `r44/xen/common/memory.c:1460-1495`, `r44/xen/arch/x86/mm/p2m.c:1175-1182`, and `r44/xen/arch/x86/include/asm/p2m.h:1065-1077`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/memory.c:acquire_resource`: checked `_acquire_resource` (`memory.c:1227`), `gnttab_acquire_resource` (`grant_table.c:4244`, same unlocked MFN return for `gt->status[]`), `compat_memory_op` (`compat/memory.c:410-475`, delegates directly to `do_memory_op` -> `acquire_resource`), `hvmemul_acquire_page` (takes `get_page_from_gfn` ref properly).
  - `xenidx.py query --tree r43 "acquire resource returns mfn without page reference then maps foreign p2m entry"`: checked `set_foreign_p2m_entry` (`p2m.c:1150`, ignores `fd` on x86, whereas ARM `xen/arch/arm/p2m.c:244` enforces `if ( !get_page(page, fd) ) return -EINVAL;`), `p2m_add_foreign` (`p2m.c:1876`, holds `get_page(page, fdom)` across `set_foreign_p2m_entry`, so NOT vulnerable).

- **Optional features / modes / parameters:**
  - Translated stubdom (`paging_mode_translate(currd)`) or PVH dom0: **off** in stock Qubes OS 4.3 (`qubes-core-admin/templates/libvirt/xen.xml:195-200` uses PV64 `stubdom-linux`, and dom0 is PV64). Guest cannot change its stubdom's or dom0's paging mode.
  - `CONFIG_IOREQ_SERVER=y`, `CONFIG_GRANT_TABLE=y`: enabled in `r43/xen/.config`.

- **Ratings:**
  - `defect: high` — Real TOCTOU cross-domain read/write memory breakout in Xen x86 (`acquire_resource()` + `set_foreign_p2m_entry()` ignoring `fd`).
  - `trigger under Qubes defaults: low` — Stock Qubes OS 4.3 uses PV64 stub domains and PV64 dom0 (`!paging_mode_translate(currd)`), so the `set_foreign_p2m_entry()` branch is not reached under Qubes 4.3 defaults (becomes high on PVH stubdom or PVH dom0 configurations).

---

## LEAD X43-0046-05 | xen/common/memory.c:596 | memory_exchange omits chunk-alignment check on nr_exchanged causing unchecked __copy_from_guest_offset before validated subrange

- **Path from caller to line:**
  1. A PV64 domain (such as a Qubes PV64 stub domain) invokes `HYPERVISOR_memory_op(XENMEM_exchange, &exch)`.
  2. `do_memory_op()` (`xen/common/memory.c:1480-1485`) calls `memory_exchange(arg)` (`:554-849`).
  3. `memory_exchange()` checks `exch.nr_exchanged <= exch.in.nr_extents` (`:579`), validates `exch.in.extent_start` only over `[exch.nr_exchanged, exch.in.nr_extents - 1]` via `guest_handle_subrange_okay()` (`:596-597`), computes `in_chunk_order = exch.out.extent_order - exch.in.extent_order` (`:605`), initializes loop index `i = exch.nr_exchanged >> in_chunk_order` (`:655`), and calls unchecked `__copy_from_guest_offset(&gmfn, exch.in.extent_start, (i << in_chunk_order) + j, 1)` (`:673-674`).

- **Controlled values and code defect:**
  The PV64 guest supplies `exch.in.extent_order = 0`, `exch.out.extent_order = 9` (`in_chunk_order = 9`), `exch.in.nr_extents = 512`, `exch.out.nr_extents = 1`, an unaligned `exch.nr_exchanged = 511`, and `exch.in.extent_start = (void *)(HYPERVISOR_VIRT_END - 511 * sizeof(xen_pfn_t))`.

  ```c
  /* xen/common/memory.c:596-601 */
      if ( !guest_handle_subrange_okay(exch.in.extent_start, exch.nr_exchanged,
                                       exch.in.nr_extents - 1) )
      {
          rc = -EFAULT;
          goto fail_early;
      }
  ```

  ```c
  /* xen/common/memory.c:655-678 */
      for ( i = (exch.nr_exchanged >> in_chunk_order);
            i < (exch.in.nr_extents >> in_chunk_order);
            i++ )
      {
          ...
          for ( j = 0; j < (1UL << in_chunk_order); j++ )
          {
              if ( unlikely(__copy_from_guest_offset(
                  &gmfn, exch.in.extent_start, (i<<in_chunk_order)+j, 1)) )
              {
                  rc = -EFAULT;
                  goto fail;
              }
  ```

  Consequences:
  - `shown`: Unlike `compat_memory_op()` (`xen/common/compat/memory.c:172`, which checks `order_delta > 0 && (cmp.xchg.nr_exchanged & ((1U << order_delta) - 1))`), native `memory_exchange()` never checks that `exch.nr_exchanged` is aligned to `1UL << in_chunk_order`. For `exch.nr_exchanged = 511` and `in_chunk_order = 9`, `guest_handle_subrange_okay()` checks only index `511` (`HYPERVISOR_VIRT_END`, where `__addr_ok` passes), while line `674` reads indices `0..510` (`HYPERVISOR_VIRT_END - 4088` .. `HYPERVISOR_VIRT_END - 8`, inside Xen's private virtual address space) using unchecked `__copy_from_guest_offset()`.
  - `shown`: On Qubes OS `r43` builds, `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` (`r43/xen/.config:72`) inserts `guest_access_mask_ptr` (`xen/arch/x86/include/asm/asm-defns.h:74-105`) into both `get_guest_size()` and `copy_from_guest_ll()`, turning any address in `[HYPERVISOR_VIRT_START, HYPERVISOR_VIRT_END)` into a non-canonical address that faults cleanly (`-EFAULT`), mitigating Xen memory reads under Qubes builds. Without that Kconfig option (or on architectures without pointer masking), `__copy_from_guest_offset()` reads up to 4088 bytes (domU) or 32,760 bytes (ptdom) below `HYPERVISOR_VIRT_END`.
  - `shown`: On failure of chunk `i`, line `843` writes back `exch.nr_exchanged = i << in_chunk_order`, moving `nr_exchanged` backwards below the value supplied by the caller.

- **Preconditions under Qubes defaults:**
  - Any PV64 domain (e.g., PV64 stub domain); HVM/PVH domains also reach line `673` before `steal_page()` rejects them at line `707`, though HVM/PVH `copy_from_user_hvm()` translates linear addresses in guest space anyway.
  - `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` is enabled in Qubes `r43/xen/.config`, mitigating out-of-range Xen VA dereference to `-EFAULT`.
  - Could not establish: none; both the missing check and the `guest_access_mask_ptr` mitigation are confirmed directly in `r43`.

- **Decisive observation for a lab test:**
  From a PV64 stub domain, call `XENMEM_exchange` with `in.extent_order = 0`, `out.extent_order = 9`, `in.nr_extents = 512`, `out.nr_extents = 1`, `nr_exchanged = 511`, and `in.extent_start` set to `HYPERVISOR_VIRT_END - 511 * 8` (or a valid guest array with an invalid MFN at index 0). Observe that `memory_exchange()` does not reject the unaligned `nr_exchanged` with `-EINVAL` (contrast `compat_memory_op`), reads index `0` below `nr_exchanged`, and writes back `exch.nr_exchanged = 0` on failure.

- **Duplicate search:**
  - `xsa-history.tsv`: **incomplete fix of XSA-212** (`938fd2586eb0`, 2017-04-04, `memory: properly check guest memory ranges in XENMEM_exchange handling`), which added `guest_handle_subrange_okay()` using `exch.nr_exchanged` without enforcing chunk alignment.
  - Upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git blame` confirms `memory_exchange()` still lacks the alignment check from `938fd2586eb0`.
  - Tracker `/srv/qubes-lab/tracker`: matches existing lead `work/XF44-0132/FINDINGS.md` (`X44-0132-06`) and `work/XV-014/VERIFY.md:210`.

- **Comparison with `r44`:**
  Identical code in `r44/xen/common/memory.c:704-709, 763, 781-782`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/memory.c:memory_exchange`: checked `compat_memory_op` (`compat/memory.c:172`, HAS the alignment check `(order_delta > 0 && (cmp.xchg.nr_exchanged & ((1U << order_delta) - 1)))`), `populate_physmap` (linear index `nr_done..nr_extents-1`, no rounding down), `do_memory_op`.
  - `xenidx.py query --tree r43 "guest_handle_subrange_okay validates from offset while copy_from_guest reads earlier index"`: checked `_raw_copy_from_guest_buf_offset` (`dm.c:22-41`, uses checked `copy_from_guest_offset` with overflow check), `__copy_mfn_to_guest_offset`, `copy_from_guest_pv`, `_handle_iomem_range`. No other `guest_handle_subrange_okay()` caller rounds `first` down before accessing.

- **Optional features / modes / parameters:**
  - `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS`: `y` in Qubes `r43/xen/.config:72` (mitigates Xen VA access on PV64; guest cannot disable).
  - PV64 domain: default for Qubes `stubdom-linux` (`qubes-core-admin/templates/libvirt/xen.xml:196-197`).

- **Ratings:**
  - `defect: medium` — Incomplete XSA-212 subrange validation allowing unchecked `__copy_from_guest_offset()` before the validated start index (bypassing `access_ok` on builds without `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS`).
  - `trigger under Qubes defaults: low` — Reachable from a PV64 stub domain, but `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` prevents reading Xen memory via `guest_access_mask_ptr`, leaving only backwards `nr_exchanged` write-back and `-EFAULT`.

---

## LEAD X43-0046-06 | xen/common/memory.c:831 | memory_exchange fail path frees stolen ownerless pages on dying domain without adjusting d->tot_pages or domain refcount

- **Path from caller to line:**
  1. A caller targeting a PV domain `d` invokes `HYPERVISOR_memory_op(XENMEM_exchange, &exch)` -> `do_memory_op()` (`xen/common/memory.c:1484`) -> `memory_exchange()` (`:554-849`).
  2. `memory_exchange()` steals one or more input pages from `d` via `steal_page(d, page, MEMF_no_refcount)` (`:707`), which clears `page->owner = NULL` and unlinks `page` from `d->page_list` while leaving `d->tot_pages` unchanged (`xen/arch/x86/mm.c:4447-4452`).
  3. A later page in the same chunk fails (`:676`, `:690`, `:701`, `:713`, or `alloc_domheap_pages` returning `NULL` at `:728`), jumping to `fail:` (`:824`).
  4. Concurrently, `d->is_dying` becomes non-zero (via `domain_kill(d)` on another CPU).
  5. At `fail:` (`:830-835`), `assign_pages(page, 1, d, MEMF_no_refcount)` returns `-EINVAL` (`xen/common/page_alloc.c:2353-2358`), and `memory_exchange()` calls `free_domheap_page(page)` (`:834`) without calling `domain_adjust_tot_pages(d, -1)` or `put_domain(d)`.

- **Controlled values and code defect:**
  The caller supplies `in.extent_start` with valid PV pages followed by an invalid MFN (or triggers `-ENOMEM` on `out_chunk_list`) while `d` concurrently transitions to `DOMDYING_dying`.

  ```c
  /* xen/common/memory.c:762-788 (out_chunk_list dying path — adjusts tot_pages) */
              if ( assign_page(page, exch.out.extent_order, d,
                               MEMF_no_refcount) )
              {
                  ...
                  dec_count = (((1UL << exch.in.extent_order) *
                                (1UL << in_chunk_order)) -
                               (j * (1UL << exch.out.extent_order)));

                  nrspin_lock(&d->page_alloc_lock);
                  drop_dom_ref = (dec_count &&
                                  !domain_adjust_tot_pages(d, -dec_count));
                  nrspin_unlock(&d->page_alloc_lock);

                  if ( drop_dom_ref )
                      put_domain(d);

                  free_domheap_pages(page, exch.out.extent_order);
                  goto dying;
              }
  ```

  ```c
  /* xen/common/memory.c:830-835 (fail: dying path — omits tot_pages adjustment) */
      while ( (page = page_list_remove_head(&in_chunk_list)) )
          if ( assign_pages(page, 1, d, MEMF_no_refcount) )
          {
              BUG_ON(!d->is_dying);
              free_domheap_page(page);
          }
  ```

  Consequences:
  - `shown`: Because `steal_page()` cleared `page_set_owner(page, NULL)` without decrementing `d->tot_pages` (`MEMF_no_refcount`), `free_domheap_page(page)` at line `834` sees `page_get_owner(pg) == NULL` (`xen/common/page_alloc.c:2496, 2519`) and frees the page without calling `domain_adjust_tot_pages(d, -1)`.
  - `shown`: `d->tot_pages` remains permanently positive after all remaining pages of `d` are relinquished, so the domain reference acquired by `get_knownalive_domain(d)` when `d->tot_pages` became non-zero (`page_alloc.c:2417-2418`) is never dropped via `put_domain(d)`, leaving `d` permanently leaked as a zombie domain.

- **Preconditions under Qubes defaults:**
  - `steal_page()` rejects HVM/PVH domains (`paging_mode_external(d)` at `xen/arch/x86/mm.c:4394`), so `d` must be a PV domain.
  - `domain_kill(d)` calls `domain_pause(d)` before setting `d->is_dying = DOMDYING_dying` (`xen/common/domain.c:1019-1020`), so a PV domain calling `memory_exchange()` on itself (`d == current->domain`) finishes the hypercall before `d->is_dying` is set.
  - Thus triggering requires a caller with `current->domain != d` targeting a PV domain `d` concurrently with `domain_kill(d)`. Under Qubes defaults, only `dom0` (trusted) holds `XSM_TARGET` over a PV domain (stub domains target HVM domains, which `steal_page()` rejects).
  - Could not establish: none; verified all `is_dying =` assignments in `r43` (`domain.c:1020` is the only transition from alive to dying).

- **Decisive observation for a lab test:**
  From dom0, race `XENMEM_exchange` targeting a PV domain `d` (with at least one valid stolen page followed by a failing extent) against `xl destroy` (`domain_kill(d)`). Observe `d` remaining in `xl list` as a zombie dying domain with `tot_pages > 0` and empty `page_list`.

- **Duplicate search:**
  - `xsa-history.tsv`: XSA-159 (`eedecb3cf0b2`) and XSA-287 (`3d4868a481ee`) updated `memory_exchange()` `fail:` error handling, leaving `domain_adjust_tot_pages()` missing here.
  - Upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git blame` on `xen/common/memory.c:918-923` (`5260e8fb93f`, `3d4868a481e`, `eedecb3cf0b`) confirms the code is unchanged.
  - Tracker `/srv/qubes-lab/tracker`: matches existing lead `work/XF44-0132/FINDINGS.md` (`X44-0132-05`) and `work/XV-014/VERIFY.md:203`.

- **Comparison with `r44`:**
  Identical code in `r44/xen/common/memory.c:938-943`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/memory.c:memory_exchange` and `xenidx.py query --tree r43 "assign_pages fails on dying domain and frees stolen page without adjusting tot_pages"`: checked `grant_table.c:2446-2463` (`gnttab_transfer` DOES lock `e->page_alloc_lock`, call `domain_adjust_tot_pages(e, -1)`, and call `put_domain(e)` on `assign_pages` failure!), `memory.c:762-788` (the `out_chunk_list` path DOES adjust `tot_pages` and call `put_domain`), `assign_pages` (`page_alloc.c:2342`), `free_domheap_pages` (`page_alloc.c:2494`). Only `memory_exchange()`'s `fail:` path omits it.

- **Optional features / modes / parameters:**
  - PV target domain `d` with `current->domain != d`: in Qubes 4.3, `stubdom-linux` is PV64, and only dom0 holds `XSM_TARGET` over it (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, dummy XSM). Untrusted domains cannot satisfy `current->domain != d` for a PV target `d`.

- **Ratings:**
  - `defect: medium` — Clear reference-count/accounting bug leaking `d->tot_pages` and `struct domain` on the `fail:` dying-domain path (inconsistent with lines `768-788` and `grant_table.c:2455`).
  - `trigger under Qubes defaults: low` — Requires `current->domain != d` on a PV domain concurrently with `domain_kill(d)`, which only trusted dom0 can perform under Qubes defaults (noted as a clear bug per brief).

---

## LEAD X43-0046-07 | xen/common/memory.c:1057 | construct_memop_from_reservation indexes d->vnuma->vnode_to_pnode without array_index_nospec and runs before XSM check

- **Path from caller to line:**
  1. Any unprivileged HVM, PVH, or PV64 qube invokes `HYPERVISOR_memory_op` with `XENMEM_increase_reservation`, `XENMEM_decrease_reservation`, or `XENMEM_populate_physmap` (native or compat).
  2. `do_memory_op()` (`xen/common/memory.c:1407-1438`): copies `reservation`, locks target domain `d = rcu_lock_domain_by_any_id(reservation.domid)` (`:1420`), and calls `construct_memop_from_reservation(&reservation, &args)` (`:1425`) **before** `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` (`:1438`).
  3. `construct_memop_from_reservation()` (`xen/common/memory.c:1042-1066`): if `r->mem_flags & XENMEMF_vnode`, locks `d->vnuma_rwlock`, extracts `vnode = XENMEMF_get_node(r->mem_flags)` (`0..255`), checks `vnode >= d->vnuma->nr_vnodes` (`:1051`), and indexes `d->vnuma->vnode_to_pnode[vnode]` (`:1057`) without `array_index_nospec()`.

- **Controlled values and code defect:**
  Any guest controls `reservation.domid` (any existing domain ID, since XSM has not yet run) and `reservation.mem_flags` (`XENMEMF_vnode` bit and 8-bit `vnode` value `0..255`).

  ```c
  /* xen/common/memory.c:1042-1066 */
      if ( r->mem_flags & XENMEMF_vnode )
      {
          nodeid_t vnode, pnode;
          struct domain *d = a->domain;

          read_lock(&d->vnuma_rwlock);
          if ( d->vnuma )
          {
              vnode = XENMEMF_get_node(r->mem_flags);
              if ( vnode >= d->vnuma->nr_vnodes )
              {
                  read_unlock(&d->vnuma_rwlock);
                  return -EINVAL;
              }

              pnode = d->vnuma->vnode_to_pnode[vnode];
              if ( pnode != NUMA_NO_NODE )
              {
                  a->memflags |= MEMF_node(pnode);
                  if ( r->mem_flags & XENMEMF_exact_node_request )
                      a->memflags |= MEMF_exact_node;
              }
          }
          read_unlock(&d->vnuma_rwlock);
      }
  ```

  Consequences:
  - `shown`: `d->vnuma->vnode_to_pnode[vnode]` is indexed with guest-controlled `vnode` (`0..255`) without `array_index_nospec(vnode, d->vnuma->nr_vnodes)`, unlike Xen's speculative-hardening convention across `grant_table.c`, `event_channel.c`, `argo.c`, and `sched.h:domain_vcpu()` under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`.
  - `shown`: Because `construct_memop_from_reservation()` runs at `do_memory_op:1425` prior to `xsm_memory_adjust_reservation()` (`:1438`), an unprivileged guest can execute `read_lock(&d->vnuma_rwlock)` and the unhardened `vnode_to_pnode[vnode]` load against any domain `d` that has `d->vnuma != NULL`. (Architecturally, both failure and XSM rejection return `start_extent`, so no architectural error-code oracle is exposed.)
  - `inferred`: Under branch misprediction of `vnode >= d->vnuma->nr_vnodes` on a domain with `d->vnuma != NULL`, Xen can speculatively load up to 255 bytes past the heap-allocated `vnode_to_pnode` array (`sizeof(nodeid_t) == 1`).

- **Preconditions under Qubes defaults:**
  - Requires target domain `d` (self or another domain) to have `d->vnuma != NULL` (set only by dom0 via `XEN_DOMCTL_setvnumainfo`).
  - Under Qubes OS 4.3 defaults, `qubes-core-admin/templates/libvirt/xen.xml` does not configure vNUMA (`d->vnuma == NULL` for all default qubes and dom0), so the `if ( d->vnuma )` block at line `1048` is not entered.
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_NUMA=y` are enabled in `r43/xen/.config`.
  - Could not establish: whether any Qubes users configure custom libvirt `<numa>` templates.

- **Decisive observation for a lab test:**
  On a Xen build with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, inspect the compiled disassembly of `construct_memop_from_reservation()` (`xen-syms`) at the `vnode_to_pnode[vnode]` access to confirm absence of `array_index_mask_nospec` / `sbb` masking after the `vnode >= d->vnuma->nr_vnodes` comparison, and confirm on a vNUMA-configured domain that `construct_memop_from_reservation()` executes prior to `xsm_memory_adjust_reservation()`.

- **Duplicate search:**
  - `xsa-history.tsv`: XSA-502 (`2afa6fea9d9e`) fixed a vNUMA teardown race in `memory.c`, without adding `array_index_nospec()` at line `1057`.
  - Upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git blame` on `xen/common/memory.c:1177-1190` shows lines unchanged since `319442762f6` (2015-03-17).
  - Tracker `/srv/qubes-lab/tracker`: not previously reported (`work/XF44-0132/LEDGER.tsv:15` marked `construct_memop_from_reservation` as `clean`; `grep vnode_to_pnode` returned no findings).

- **Comparison with `r44`:**
  Identical code in `r44/xen/common/memory.c:1195-1213`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/memory.c:construct_memop_from_reservation`: checked `do_memory_op` (`XENMEM_get_vnumainfo` at `memory.c:1710-1835` only copies arrays sequentially by loop counter, no guest-indexed lookup into `vnode_to_pnode`), `compat_memory_op`, `mem_access_memop`.
  - `xenidx.py query --tree r43 "guest controlled vnuma vnode index into array without array_index_nospec"`: checked `vnuma_init` (`domctl.c:230-292`, dom0-only `XEN_DOMCTL_setvnumainfo`), `vnuma_alloc` (`domctl.c:188-225`, dom0-only), `altp2m_vcpu_idx` (`altp2m.h:29`, internal vCPU index). No other guest-indexed `vnode_to_pnode` lookup exists in `r43`.

- **Optional features / modes / parameters:**
  - Domain vNUMA (`d->vnuma != NULL`): **off by default** in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml` emits no `<numa>` / `vnuma` configuration; guest cannot enable `d->vnuma` itself, as `XEN_DOMCTL_setvnumainfo` is dom0-only).
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY`: `y` in Qubes `r43/xen/.config:70`.

- **Ratings:**
  - `defect: low` — Missing `array_index_nospec()` on a 1-byte guest-controlled index into `vnode_to_pnode[]` (bounded to +255 bytes speculative OOB) plus pre-XSM execution order.
  - `trigger under Qubes defaults: low` — `d->vnuma` is `NULL` by default on all Qubes OS domains, making the `if ( d->vnuma )` body unreachable unless vNUMA is explicitly configured by dom0.
