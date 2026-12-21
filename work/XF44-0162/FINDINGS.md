# Findings: X44-0162

Chunk: `X44-0162` | tree: `r44` | files: `xen/drivers/passthrough/vtd/dmar.c:1-1263`, `xen/drivers/passthrough/vtd/extern.h:1-115`.

## LEAD X44-0162-01 | xen/drivers/passthrough/vtd/dmar.c:1162 | Out-of-bounds heap read past rmrr->scope.devices via for_each_rmrr_device() reachable from any unprivileged guest

- **Path from attacker to the line:**
  1. Guest hypercall entry:
     - HVM/PVH 64-bit: `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-33`) -> `do_memory_op()` (`xen/common/memory.c:1550, 1995-2011`, `case XENMEM_reserved_device_memory_map`).
     - HVM 32-bit compat: `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-35`) -> `compat_memory_op()` (`xen/common/compat/memory.c:57, 382-398`, `case XENMEM_reserved_device_memory_map`).
     - PV64 (e.g., stub domain): `_pv_hypercall()` (`xen/arch/x86/pv/hypercall.c:47`) -> `do_memory_op()` (`xen/common/memory.c:1995-2011`).
  2. `iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/iommu.c:678-689`), which dispatches `ops->get_reserved_device_memory` with no privilege check.
  3. `intel_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/vtd/dmar.c:1155-1181`), which loops at `dmar.c:1162` using `for_each_rmrr_device ( rmrr, bdf, i )` (defined in `xen/drivers/passthrough/vtd/dmar.h:107-111`).

- **What the attacker controls and what goes wrong:**
  Any unprivileged guest triggers execution of `intel_iommu_get_reserved_device_memory()` via `__HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, &arg)` with valid `flags` (`0` or `XENMEM_RDM_ALL`) and valid guest handle (`nr_entries = 0` suffices).

  At boot, each RMRR's `scope.devices` array is allocated for exact size `devices_cnt` elements of `u16` with no trailing zero sentinel:
  ```c
  /* xen/drivers/passthrough/vtd/dmar.c:323-331 */
  if ( cnt > 0 )
  {
      scope->devices = xzalloc_array(u16, cnt);
      if ( !scope->devices )
          return -ENOMEM;

      gfx_only = drhd && !drhd->include_all;
  }
  scope->devices_cnt = cnt;
  ```
  ```c
  /* xen/drivers/passthrough/vtd/dmar.c:1007-1034 */
  rmrr->scope.devices = xmalloc_array(u16, dev_count);
  ...
  rmrr->scope.devices_cnt = dev_count;
  ```

  `intel_iommu_get_reserved_device_memory()` iterates RMRRs via `for_each_rmrr_device`:
  ```c
  /* xen/drivers/passthrough/vtd/dmar.c:1155-1180 */
  int cf_check intel_iommu_get_reserved_device_memory(
      iommu_grdm_t *func, void *ctxt)
  {
      struct acpi_rmrr_unit *rmrr, *rmrr_cur = NULL;
      unsigned int i;
      u16 bdf;

      for_each_rmrr_device ( rmrr, bdf, i )
      {
          int rc;

          if ( rmrr == rmrr_cur )
              continue;

          rc = func(PFN_DOWN(rmrr->base_address),
                    PFN_UP(rmrr->end_address) - PFN_DOWN(rmrr->base_address),
                    PCI_SBDF(rmrr->segment, bdf).sbdf, ctxt);
  ...
  ```
  where `for_each_rmrr_device` (`xen/drivers/passthrough/vtd/dmar.h:107-111`) is:
  ```c
  #define for_each_rmrr_device(rmrr, bdf, idx)            \
      list_for_each_entry(rmrr, &acpi_rmrr_units, list)   \
          /* assume there never is a bdf == 0 */          \
          for (idx = 0; (bdf = rmrr->scope.devices[idx]) && \
                   idx < rmrr->scope.devices_cnt; idx++)
  ```

  Because the left operand of `&&` is evaluated before the right operand:
  - **Consequence 1 (`shown`):** On every RMRR unit whose `devices[0..devices_cnt-1]` are all non-zero (every normal RMRR), when `idx` increments to `rmrr->scope.devices_cnt`, `(bdf = rmrr->scope.devices[idx])` executes an out-of-bounds 2-byte heap read one `u16` past the end of `rmrr->scope.devices` before `idx < rmrr->scope.devices_cnt` terminates the loop. Even if `rmrr == rmrr_cur` is set on the first matching device (`dmar.c:1166-1167, 1176-1177`), the inner `for` loop still continues until `idx == rmrr->scope.devices_cnt` and performs the out-of-bounds read.
  - **Consequence 2 (`shown`):** In `xen/common/xmalloc_tlsf.c:35,54,617-637`, `MEM_ALIGN` is 16 bytes (`sizeof(void *) * 2`) and small allocations are rounded up to `MEM_ALIGN` (16 bytes, or 8 `u16` entries). Whenever `devices_cnt` is a multiple of 8 (e.g., 8 or 16 devices in an RMRR scope; `MAX_USER_RMRR_DEV` is 20), `2 * devices_cnt` fills the TLSF payload with zero trailing padding, so `rmrr->scope.devices[devices_cnt]` reads 2 bytes directly from the next TLSF chunk's `bhdr_t` metadata header.
  - **Consequence 3 (`shown`):** If an RMRR scope contains a device with `bdf == 0` (`00:00.0`, e.g., on PCI segment > 0 or a firmware RMRR listing `00:00.0`), `(bdf = rmrr->scope.devices[idx])` evaluates to 0 and terminates the inner loop early, skipping `00:00.0` and all later devices in that RMRR.
  - **Consequence 4 (`inferred`):** Under KASAN/UBSan/guard-page allocators (or if an RMRR scope had >= 2048 devices allocated via `xmalloc_whole_pages` ending on an unmapped page boundary), the OOB read faults and crashes Xen. Under stock Qubes release builds (`xmalloc_tlsf`, `CONFIG_DEBUG` off, small firmware RMRR scopes), the OOB value is discarded immediately when `idx < rmrr->scope.devices_cnt` evaluates false, so neither hypervisor crash nor OOB heap content leak occurs.

- **Preconditions under Qubes defaults:**
  - Host CPU/chipset with Intel VT-d enabled (`iommu_enabled == true`) and at least one ACPI DMAR RMRR entry (or Xen `rmrr=` / extra reserved range). Most Intel Qubes hosts have at least one RMRR (IGD/USB).
  - Any unprivileged domain type: PVH AppVM, HVM qube (64-bit or 32-bit compat), PV64 stub domain, or driver domain (`sys-net`/`sys-usb`). No PCI passthrough required.
  - XSM is disabled (`# CONFIG_XSM is not set` in `r44/xen/.config`).
  - What could not be established: whether any real Intel host ACPI DMAR RMRR table in the wild has `devices_cnt` large enough to cross a page boundary (`>= 2048`); in practice real firmware RMRRs have 1-20 devices, so under stock non-sanitized Qubes release builds a page fault is not expected.

- **Decisive observation for a lab test:**
  Invoke `__HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, ...)` with `flags = XENMEM_RDM_ALL` and `nr_entries = 0` from an unprivileged PVH or HVM AppVM on an Intel VT-d host (or a QEMU Q35 `intel-iommu` VM booted with `rmrr=0xf0=00:02.0`) running a Xen build with UBSan/KASAN or instrumentation on `for_each_rmrr_device` (`dmar.c:1162`). Observe an out-of-bounds read of size 2 at `rmrr->scope.devices[rmrr->scope.devices_cnt]` triggered directly by the unprivileged domain (and on `rmrr=` with 8 devices, observe the read hitting byte offset 16, inside the adjacent TLSF chunk header).

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`): **not fixed**. `xen/drivers/passthrough/vtd/dmar.h:107-111` still has `(bdf = rmrr->scope.devices[idx]) && idx < rmrr->scope.devices_cnt` (introduced in `f800030ddb`, index variable fixed in `7d621b2b12`), and `xen/drivers/passthrough/vtd/dmar.c:1162` still uses it.
  - `xsa-history.tsv`: no XSA listed for `dmar.c` or `dmar.h`.
  - Tracker `/srv/qubes-lab/tracker`: **previously found by earlier audit** (`work/H2-public-fixes/kits/xen-vtd-fault-regs-rmrr/0002-VT-d-check-the-index-before-reading-the-RMRR-device-.patch`, `work/XK-e2e2/`, `work/XEN-VTD-REPLY-20261214/`; patch 2/2 was held and never reached `xen-devel` due to SMTP limit, per `XEN-VTD-REPLY-20261214/SUMMARY.md`). **New reachability fact found here:** `work/H2-public-fixes/SUMMARY.md:12` classified this defect as "Boot/resume only"; in fact `dmar.c:1162` makes it directly triggerable at runtime by any unprivileged guest via `XENMEM_reserved_device_memory_map`.

- **Comparison with `r43`:**
  Identical code in `r43`: `diff -u r43/xen/drivers/passthrough/vtd/dmar.c r44/xen/drivers/passthrough/vtd/dmar.c` is empty, and `r43/xen/drivers/passthrough/vtd/dmar.h:107-111` has the identical `for_each_rmrr_device` macro.

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/vtd/dmar.c:intel_iommu_get_reserved_device_memory -k 15`:
    - `xen/drivers/passthrough/amd/iommu_map.c:694-768` (`amd_iommu_get_reserved_device_memory`): checks `bdf < ivrs_bdf_entries` before indexing `ivrs_mappings[bdf]`; no OOB read (note: runs 65,536 iterations without preemption, outside this chunk).
    - `xen/drivers/passthrough/vtd/iommu.c`: 9 other call sites of the same `for_each_rmrr_device` macro (`iommu.c:1708, 2331, 2387, 2592, 2831, 2875, 2897, 2920, 3190`, including `intel_iommu_assign_device`, `intel_iommu_add_device`, `intel_iommu_remove_device`), all carrying the exact same OOB read on dom0/toolstack/boot paths.
    - `xen/drivers/passthrough/vtd/dmar.c:224` (`acpi_find_matched_drhd_unit`), `529`, `570`, `764`, `1015`: all check `i < devices_cnt` before indexing `devices[i]`.
  - `xenidx.py query --tree r44 "loop reading array element before checking index against element count" -k 15`:
    - Checked `qinval_next_index` (`vtd/qinval.c:51-67`, register polling, no array read), `radix_tree_next_hole` (`common/radix-tree.c:287-301`, checks `i < max_scan` first), `hpet_check_access_length` (`arch/x86/hvm/hpet.c:138-154`, length/alignment check), `is_pci_in_array` (`tools/libs/light/libxl_pci.c:356-367`, checks `i < num` first).
    - Also grepped all `#define for_each_` in `xen/drivers/passthrough/` and all `for (` loops in `xen/drivers/passthrough/vtd/`: no other macro or loop in `vtd/` reads an array element before its bounds check.

- **Optional features, modes, and parameters:**
  - Intel VT-d IOMMU (`iommu_enable` / `iommu_enabled`): default `true` in Xen (`xen/drivers/passthrough/iommu.c:32`: `bool __initdata iommu_enable = 1;`) and required/enabled by default on Qubes OS Intel hosts (`qubes-core-admin/qubes/app.py:376`, `qubes-vmm-xen/1014-libxl-conditionally-allow-PCI-passthrough-on-PV-with.patch`). Guest cannot change it.
  - `CONFIG_HAS_PASSTHROUGH`: enabled in Qubes `r44/xen/.config` (via `CONFIG_HAS_PCI=y`). Guest cannot change it.
  - `CONFIG_XSM`: disabled in Qubes (`# CONFIG_XSM is not set` in `qubes-vmm-xen/config:83` and `r44/xen/.config`). Guest cannot change it.
  - Host ACPI DMAR RMRR entries: firmware-defined on Intel platforms (not a Xen/Qubes config option; optional Xen `rmrr=` cmdline adds more). Guest cannot change it.

- **Ratings:**
  - `defect: high` — Unconditional 2-byte heap out-of-bounds read (C undefined behavior) on every RMRR traversal in `for_each_rmrr_device()`, plus silent device omission if `bdf == 0`, still unfixed in `r43`, `r44`, and upstream `119f9b8f47`.
  - `trigger under Qubes defaults: high` — Any unprivileged HVM/PVH/PV64 qube reaches `dmar.c:1162` via `XENMEM_reserved_device_memory_map` on any Intel VT-d host with at least one RMRR (note: impact on stock non-sanitized Qubes release builds is low because the OOB value is not leaked and TLSF allocations for small RMRRs sit inside mapped heap pages, whereas sanitized/hardened builds crash immediately).

---

## LEAD X44-0162-02 | xen/drivers/passthrough/vtd/dmar.c:1155 | Unprivileged guests can query host RMRR physical addresses and host PCI SBDFs via XENMEM_reserved_device_memory_map

- **Path from attacker to the line:**
  1. Guest hypercall entry:
     - HVM/PVH 64-bit: `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-33`) -> `do_memory_op()` (`xen/common/memory.c:1550, 1995-2020`, `case XENMEM_reserved_device_memory_map`).
     - HVM 32-bit compat: `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-35`) -> `compat_memory_op()` (`xen/common/compat/memory.c:57, 382-407`, `case XENMEM_reserved_device_memory_map`).
     - PV64 (e.g., stub domain): `_pv_hypercall()` (`xen/arch/x86/pv/hypercall.c:47`) -> `do_memory_op()` (`xen/common/memory.c:1995-2020`).
  2. `iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/iommu.c:678-690`).
  3. `intel_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/vtd/dmar.c:1155-1181`), invoking callback `get_reserved_device_memory()` (`xen/common/memory.c:1227-1254` or `xen/common/compat/memory.c:27-54`).

- **What the attacker controls and what goes wrong:**
  In `xen/include/public/memory.h:367,580-614`, `XENMEM_reserved_device_memory_map` is defined inside `#if defined(__XEN__) || defined(__XEN_TOOLS__)` with the comment:
  ```c
  /*
   * With some legacy devices, certain guest-physical addresses cannot safely
   * be used for other purposes, e.g. to map guest RAM.  This hypercall
   * enumerates those regions so the toolstack can avoid using them.
   */
  #define XENMEM_reserved_device_memory_map   27
  ```
  The sole consumer in the Xen tree is dom0's `libxl` (`tools/libs/light/libxl_dm.c:393,405` via `xc_reserved_device_memory_map`). However, unlike `XENMEM_machine_memory_map` (`xen/arch/x86/mm.c:4846`, gated by `xsm_machine_memory_map(XSM_PRIV)`), `XENMEM_reserved_device_memory_map` has no XSM or privilege check in `do_memory_op`, `compat_memory_op`, `iommu_get_reserved_device_memory`, or `intel_iommu_get_reserved_device_memory`:
  ```c
  /* xen/common/memory.c:1995-2020 */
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
      ...
  ```
  ```c
  /* xen/drivers/passthrough/vtd/dmar.c:1155-1178 */
  int cf_check intel_iommu_get_reserved_device_memory(
      iommu_grdm_t *func, void *ctxt)
  {
      struct acpi_rmrr_unit *rmrr, *rmrr_cur = NULL;
      unsigned int i;
      u16 bdf;

      for_each_rmrr_device ( rmrr, bdf, i )
      {
          int rc;

          if ( rmrr == rmrr_cur )
              continue;

          rc = func(PFN_DOWN(rmrr->base_address),
                    PFN_UP(rmrr->end_address) - PFN_DOWN(rmrr->base_address),
                    PCI_SBDF(rmrr->segment, bdf).sbdf, ctxt);
  ...
  ```
  ```c
  /* xen/common/memory.c:1227-1254 */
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

  The guest controls `grdm.map.flags`, `grdm.map.nr_entries`, `grdm.map.buffer`, and `grdm.map.dev.pci.{seg, bus, devfn}`:
  - **Consequence 1 (`shown`):** With `flags = XENMEM_RDM_ALL`, any unprivileged HVM, PVH, or PV64 guest (even an isolated AppVM with no PCI passthrough) receives the exact host physical page frame numbers (`start_pfn`, `nr_pages`) of all host VT-d RMRR regions (BIOS/IGD stolen memory, USB BIOS handoff buffers, ME/chipset reserved physical regions, plus any admin-configured `rmrr=` ranges).
  - **Consequence 2 (`shown`):** With `flags = 0`, any unprivileged guest can iterate arbitrary `(seg, bus, devfn)` values and observe `nr_entries > 0` exclusively for host PCI SBDFs listed in the host ACPI DMAR RMRR table, enumerating host PCI hardware topology (e.g., exact SBDFs of host IGD, USB controllers, BMC/IPMI devices) across the guest isolation boundary.
  - **Consequence 3 (`inferred`):** Enables cross-qube host hardware fingerprinting (identifying exact machine model/BIOS configuration and host physical memory layout from inside an unprivileged AppVM such as an anonymous Tor/Whonix qube). Does not expose Xen/dom0 secret data or arbitrary host memory contents.

- **Preconditions under Qubes defaults:**
  - Intel VT-d IOMMU enabled (`iommu_enabled == true`, Qubes default on Intel hosts) with at least one RMRR entry in host ACPI DMAR (or Xen `rmrr=`).
  - Any unprivileged PVH AppVM, HVM qube (64-bit or 32-bit compat), PV64 stub domain, or driver domain. No PCI passthrough required.
  - `CONFIG_XSM` is disabled (`# CONFIG_XSM is not set`).
  - Note: the primary missing XSM check sits in `xen/common/memory.c:1995` and `xen/common/compat/memory.c:382` (or `xen/drivers/passthrough/iommu.c:678`), while `dmar.c:1155` supplies the host RMRR physical frames and host PCI SBDFs that are returned.

- **Decisive observation for a lab test:**
  From an unprivileged PVH or HVM AppVM with zero PCI devices assigned, issue `__HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, ...)` first with `flags = XENMEM_RDM_ALL` and then with `flags = 0` probing host PCI SBDFs (e.g., `0000:00:02.0` or `0000:00:14.0`). Observe the hypercall succeeding (`rc == 0` or `-ENOBUFS` with `nr_entries > 0`) instead of `-EPERM`/`-EACCES`, returning host physical RMRR `start_pfn`/`nr_pages` matching dom0's `xl dmesg` RMRR entries and matching only host PCI SBDFs present in ACPI DMAR.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`): **not fixed**. `xen/common/memory.c:1975-2000` still has no XSM or privilege check on `XENMEM_reserved_device_memory_map` (unchanged in access control since introduction in `9568438113`).
  - `xsa-history.tsv`: no XSA listed for `dmar.c` or `XENMEM_reserved_device_memory_map`.
  - Tracker `/srv/qubes-lab/tracker`: **previously noted, not filed as a separate advisory/submission**. `work/EXP-U19/covered-clean.md:73` noted the missing XSM check on `XENMEM_reserved_device_memory_map` and judged it low-impact (static firmware RMRR ranges without Xen/dom0 secrets); `work/XF44-0007/CHECKLIST.md:79` noted it in passing without opening a lead. No entry in `docs/submissions.md` or `advisories/`.

- **Comparison with `r43`:**
  Identical code in `r43`: `r43/xen/drivers/passthrough/vtd/dmar.c:1155-1181` is byte-identical, `r43/xen/common/memory.c:1838-1863` and `r43/xen/common/compat/memory.c:382-407` likewise omit any XSM/privilege check.

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/vtd/dmar.c:intel_iommu_get_reserved_device_memory -k 15`:
    - `xen/drivers/passthrough/amd/iommu_map.c:694-768` (`amd_iommu_get_reserved_device_memory`): reachable via the exact same unprivileged `XENMEM_reserved_device_memory_map` path on AMD-Vi hosts, exposing IVMD/exclusion physical ranges and host PCI SBDFs (and additionally iterating `bdf = 0..65535` with `pcidevs_lock()` and no preemption).
    - `xen/common/memory.c:1227-1254` and `xen/common/compat/memory.c:27-54`: both native and 32-bit compat callbacks share the missing privilege check (and `compat/memory.c:27-54` additionally omits `if ( !nr ) return 1;`).
  - `xenidx.py query --tree r44 "memory_op hypercall returning reserved device or host physical memory ranges without privilege check" -k 15`:
    - Checked `do_memory_op` (`xen/common/memory.c:1641-1646`: `XENMEM_maximum_ram_page` also returns host `max_page` without XSM check; `XENMEM_current_reservation`/`maximum_reservation`/`maximum_gpfn` check `xsm_memory_stat_reservation(XSM_TARGET, ...)` at `1664`), `mem_access_memop` (`xen/common/mem_access.c:50`: checks `xsm_mem_access(XSM_DM_PRIV, d)`), `arch_memory_op` (`xen/arch/x86/mm.c:4846`: `XENMEM_machine_memory_map` checks `xsm_machine_memory_map(XSM_PRIV)`).

- **Optional features, modes, and parameters:**
  - Intel VT-d IOMMU (`iommu_enable` / `iommu_enabled`): default `true` in Xen (`xen/drivers/passthrough/iommu.c:32`) and enabled by default on Qubes OS Intel hosts (`qubes-core-admin/qubes/app.py:376`). Guest cannot change it.
  - `CONFIG_HAS_PASSTHROUGH`: enabled in Qubes `r44/xen/.config` (via `CONFIG_HAS_PCI=y`). Guest cannot change it.
  - `CONFIG_XSM`: disabled in Qubes (`# CONFIG_XSM is not set` in `qubes-vmm-xen/config:83` and `r44/xen/.config`). Guest cannot change it.
  - `XENMEM_reserved_device_memory_map` (`hvm_memory_op` / `do_memory_op` / `compat_memory_op`): unconditionally compiled and exposed to HVM, PVH, and PV64 domains. Guest cannot change hypercall availability, and needs no opt-in feature.

- **Ratings:**
  - `defect: medium` — A `#if defined(__XEN__) || defined(__XEN_TOOLS__)` toolstack-only hypercall lacks any XSM/privilege check (`XSM_PRIV`), violating parity with `XENMEM_machine_memory_map` and exposing host physical RMRR addresses and host PCI SBDFs to arbitrary guests (real cross-boundary host information leak / fingerprinting, though not exposing secrets or host memory contents).
  - `trigger under Qubes defaults: high` — Any unprivileged PVH or HVM AppVM on any Intel VT-d Qubes host with an RMRR can invoke it unconditionally with zero preconditions.
