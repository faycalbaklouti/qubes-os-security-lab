# Findings: X44-0130 (`xen/common/compat/memory.c:1-746`, tree `r44`)

## LEAD X44-0130-01 | xen/common/compat/memory.c:516 | XENMEM_increase_reservation reads stale xlat buffer and hits host BUG_ON (XSA-550, unpatched in r44/r43)

- **Path from attacker to line:**
  1. Any HVM or PVH qube or driver domain switches a vCPU to 32-bit, 16-bit, or real mode (CPL 0 or real mode) and issues `vmcall` / `vmmcall` with `EAX = __HYPERVISOR_memory_op (12)`.
  2. `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4613`) or `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2919`) -> `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:174-175`, sets `curr->hcall_compat = true`) -> `call_handlers_hvm32` -> `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:35`) -> `compat_memory_op()` (`xen/common/compat/memory.c:57`). (Also reachable through `hvm_do_multicall_call()` at `hypercall.c:213`.)
  3. First, an earlier compat hypercall on the same vCPU leaves a 64-bit value with non-zero upper 32 bits at `COMPAT_ARG_XLAT_VIRT_BASE + 32` (for example, `XENMEM_exchange` with `in.nr_extents = out.nr_extents = nr_exchanged = 0` writes `nat.xchg->out.extent_start = COMPAT_ARG_XLAT_VIRT_BASE + 72` (`0x00000200_80000048UL` on vCPU 0) at `offsetof(struct xen_memory_exchange, out.extent_start) == 32` via `compat/memory.c:209,229`).
  4. Next, on the same vCPU, the guest invokes `compat_memory_op(XENMEM_increase_reservation, arg)` with `domid = DOMID_SELF`, `nr_extents >= 1`, and non-null `extent_start` while `d->tot_pages < d->max_pages` (achievable by any qube after `XENMEM_decrease_reservation` on one of its own pages).
  5. `compat_memory_op()` (`:115-143`) points `nat.rsrv->extent_start` at `space = (xen_pfn_t *)(nat.rsrv + 1)` (`COMPAT_ARG_XLAT_VIRT_BASE + 32`, since `sizeof(struct xen_memory_reservation) == 32`) without initializing `*space`, then calls `do_memory_op()` (`:481`) -> `increase_reservation()` (`xen/common/memory.c:115-160`) -> returns `rc >= 1` -> `compat_memory_op()` copy-back loop (`:509-518`).

- **What the attacker controls and what goes wrong:**
  - The guest controls the prior compat hypercall populating the per-vCPU `COMPAT_ARG_XLAT_VIRT_BASE` buffer and supplies `op = XENMEM_increase_reservation`, `domid = DOMID_SELF`, `nr_extents >= 1`, and a non-null `extent_start` handle.
  - Quoted code (`xen/common/compat/memory.c:115-136` and `508-518`):
    ```c
    115: space = (xen_pfn_t *)(nat.rsrv + 1);
    119: if ( !compat_handle_is_null((_s_)->extent_start) )
    120: {
    121:     set_xen_guest_handle((_d_)->extent_start, space - start_extent);
    122:     if ( op != XENMEM_increase_reservation )
    123:     {
    ...
    508: end_extent = split >= 0 ? rc : cmd >> MEMOP_EXTENT_SHIFT;
    509: if ( (op != XENMEM_decrease_reservation) &&
    510:      !guest_handle_is_null(nat.rsrv->extent_start) )
    511: {
    512:     for ( ; start_extent < end_extent; ++start_extent )
    513:     {
    514:         compat_pfn_t pfn = nat.rsrv->extent_start.p[start_extent];
    515:
    516:         BUG_ON(pfn != nat.rsrv->extent_start.p[start_extent]);
    ```
  - In `increase_reservation()` (`xen/common/memory.c:148`), Xen only writes allocated MFNs to `a->extent_list` when `!paging_mode_translate(d)`. For translated domains (all HVM and PVH qubes), `increase_reservation()` allocates the page and leaves `nat.rsrv->extent_start.p[0]` untouched.
  - Consequences:
    - `shown`: When the stale 64-bit value at `COMPAT_ARG_XLAT_VIRT_BASE + 32` exceeds `UINT32_MAX` (such as `0x00000200_80000048UL` left by a preceding zero-extent `XENMEM_exchange`), `pfn != nat.rsrv->extent_start.p[start_extent]` evaluates true and unconditionally executes `BUG()` (`xen/include/xen/bug.h:131`, active in release builds), panicking and crashing the entire Xen host.
    - `shown`: When the stale 64-bit value has zero upper 32 bits, `:517` copies stale data from the vCPU's own previous compat hypercall into the guest's `extent_start` buffer (whereas native `do_memory_op()` leaves it untouched; pages are initially zeroed by `clear_domain_page()` in `create_perdomain_mapping()` at `xen/arch/x86/mm.c:6376`, so no cross-domain memory is exposed).

- **Preconditions under Qubes defaults:**
  - Any unprivileged HVM or PVH qube (AppVM, DispVM, HVM, or driver domain) with kernel execution, running on Qubes Xen `r44` (`4.22.0-1`) or `r43` (`4.19.6-9`) without XSA-550 applied.
  - `CONFIG_COMPAT=y`, `CONFIG_HVM=y`, `# CONFIG_XSM is not set` (`xsm_memory_adjust_reservation(XSM_TARGET, curr_d, curr_d)` allows `DOMID_SELF`), `# CONFIG_DEBUG is not set` (`BUG_ON` remains enabled).
  - Could not establish whether a newer unbuilt `qubes-vmm-xen` release after `r44` `9b0525df4bcc` / `r43` `60777e871b5a` has since queued XSA-550.

- **Decisive observation for a lab test:**
  - On unpatched `r44` or `r43`, observe whether Xen hits `Xen BUG at common/compat/memory.c:516` (host panic) when a 32-bit compat call to `XENMEM_increase_reservation` (`nr_extents = 1`, non-null `extent_start`, `DOMID_SELF`, with `tot_pages < max_pages`) immediately follows a 32-bit compat call that writes a >32-bit value at offset 32 of `COMPAT_ARG_XLAT_VIRT_BASE`; after applying XSA-550, the same sequence returns `1` without panicking or writing stale data to `extent_start`.

- **Duplicate search:**
  - **Known upstream XSA / tracker duplicate (still unpatched in `r44` and `r43`):** `xsa-history.tsv` lists `XSA-550` (`5bbc5247c3fb`, CVE-2026-142567, published 10-11 Dec 2026, backports `stable-4.22 ef846c1186`, `stable-4.19 272fc1e923`).
  - `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`, `dev-qubes`): `git log -L 508,535:xen/common/compat/memory.c` shows commits `6c6d249dd5`, `f423003436`, `b8a7efe852`; XSA-550 is not yet merged in `/srv/qubes-lab/repos/xen` or in the `r44`/`r43` trees.
  - `/srv/qubes-lab/tracker`: already recorded as `11327-03` / `XSA-550` in `work/H3-xen-boundary/publish/11327-03-compat-increase-reservation.md`, `work/E-lab-freshness/xsa/xsa550.patch`, and `work/N1-xen-fresh/xsa-mapping.md`. Do not re-report upstream; track only as missing backport in `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`).

- **Comparison with `r43`:**
  - Identical vulnerable code in `/srv/lanes/xenwave/trees/r43/xen/common/compat/memory.c:115-136, 508-518` (the only diff between `r43` and `r44` in this file is `32` -> `BITS_PER_INT` at `:165-166`).

- **Variants:**
  - `xenidx.py similar r44:xen/common/compat/memory.c:compat_memory_op -k 15`: checked `compat_arch_memory_op` (`xen/arch/x86/x86_64/compat/mm.c:12-175`), `compat_mmuext_op` (`compat/mm.c:180-326`), `compat_vcpu_op` (`xen/arch/x86/x86_64/domain.c:32-128`), and `do_memory_op` (`xen/common/memory.c:1550-2035`), plus `xen/common/compat/grant_table.c` and all `BUG_ON` sites in `xen/common/compat/` and `xen/arch/x86/x86_64/compat/`.
  - `xenidx.py query --tree r44 "compat hypercall argument translation BUG_ON truncation or hypercall_xlat_continuation" -k 15`: checked `hypercall_xlat_continuation` (`xen/arch/x86/hypercall.c:115-217`, mitigated against upper-half GPR spoofing by XSA-454 `hvm_sanitize_regs_fields` at `vmx.c:4191`/`svm.c:2516`) and `XENMEM_populate_physmap` / `XENMEM_exchange` in `compat/memory.c` (both initialize all `.extent_start` slots from 32-bit `compat_pfn_t`, so upper 32 bits are zero when translated domains leave them untouched). No other stale-xlat `BUG_ON` variant found.

- **Optional features/modes/parameters and Qubes defaults:**
  - `CONFIG_COMPAT=y`, `CONFIG_HVM=y`: enabled in `r44/xen/.config` (guest cannot change).
  - Guest `virt_mode`: AppVMs default to `pvh` (`qubes-core-admin/qubes/vm/qubesvm.py:261`), PCI/HVM qubes run `hvm`; both have `paging_mode_translate(d) == true` and allow 32-bit compat-mode `vmcall`/`vmmcall` (guest kernel can switch vCPU mode freely).
  - `d->tot_pages < d->max_pages`: default `maxmem` is `min(memory * 10, host_mem / 2)` for AppVMs (`qubes-core-admin/qubes/vm/qubesvm.py:291-308`), and any qube can reduce `tot_pages` via `XENMEM_decrease_reservation` on itself.

- **Ratings:**
  - `defect: high` — Unconditional host `BUG()` crash via uninitialized per-vCPU xlat slot on translated `XENMEM_increase_reservation`.
  - `trigger under Qubes defaults: high` — Reachable by any unprivileged HVM or PVH qube on unpatched `r44`/`r43` (note: already fixed upstream as XSA-550).

---

## LEAD X44-0130-02 | xen/common/compat/memory.c:193 | Un-ratelimited host printk in XENMEM_exchange lets unprivileged HVM/PVH guests flood Xen console

- **Path from attacker to line:**
  1. Any unprivileged HVM or PVH qube or driver domain invokes `vmcall` / `vmmcall` in 32-bit, 16-bit, or real mode with `EAX = __HYPERVISOR_memory_op (12)`, `EBX = XENMEM_exchange (11)`, `ECX = &cmp_xchg`.
  2. `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4613`) or `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2919`) -> `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:174-175`) -> `hvm_memory_op()` (`hypercall.c:35`) -> `compat_memory_op()` (`xen/common/compat/memory.c:157-196`).

- **What the attacker controls and what goes wrong:**
  - The guest controls `cmp.xchg.in.extent_order`, `cmp.xchg.out.extent_order`, `in.nr_extents`, `out.nr_extents`, and `nr_exchanged` (e.g., `in.extent_order = 0`, `out.extent_order = 10`, `in.nr_extents = out.nr_extents = nr_exchanged = 0`).
  - Quoted code (`xen/common/compat/memory.c:165-196`):
    ```c
    165: if ( cmp.xchg.in.extent_order >= BITS_PER_INT ||
    166:      cmp.xchg.out.extent_order >= BITS_PER_INT )
    167:     return -EPERM;
    ...
    188: end_extent = (COMPAT_ARG_XLAT_SIZE - sizeof(*nat.xchg)) /
    189:              (((1U << ABS(order_delta)) + 1) *
    190:               sizeof(*space));
    191: if ( end_extent == 0 )
    192: {
    193:     printk("Cannot translate compatibility mode XENMEM_exchange extents (%u,%u)\n",
    194:            cmp.xchg.in.extent_order, cmp.xchg.out.extent_order);
    195:     return -E2BIG;
    196: }
    ```
  - This runs before `do_memory_op()` / `xsm_memory_exchange()` / `max_order()`. Whenever `ABS(order_delta) >= 10` (since `((1U << 10) + 1) * 8 = 8200 > 8120 = COMPAT_ARG_XLAT_SIZE - sizeof(*nat.xchg)`), `end_extent` is `0` and line 193 calls bare `printk(...)` without `XENLOG_G_*` (or `gprintk`/`gdprintk`).
  - In Xen release builds (`# CONFIG_DEBUG is not set` -> `NDEBUG`), `xen/drivers/char/console.c:151-167` defines `XENLOG_LOWER_THRESHOLD = 3`, `XENLOG_UPPER_THRESHOLD = 3`, and `XENLOG_DEFAULT = 2` (`XENLOG_INFO`), whereas guest messages use `XENLOG_GUEST_LOWER_THRESHOLD = 0` and `XENLOG_GUEST_UPPER_THRESHOLD = 2`. In `printk_prefix_check()` (`console.c:879-910`), bare `printk()` gets `loglvl = XENLOG_DEFAULT (2) < lower_thresh (3)`, so `printk_ratelimit()` is never consulted and every call prints unconditionally while holding global `console_lock` with local interrupts disabled (`console.c:1013-1014`).
  - Consequences:
    - `shown`: Any unprivileged HVM or PVH qube can unconditionally flood Xen's console ring buffer (`conring` / `xl dmesg`) at hypercall rate, evicting legitimate hypervisor warnings/errors and repeatedly acquiring global `console_lock` with IRQs disabled.
    - `inferred`: On Qubes hosts configured with a serial or VGA console (overriding `console=none`, e.g., debugging or server setups with `console=com1`), un-ratelimited synchronous console writes under IRQ-disabled `console_lock` can stall pCPUs and cause host-wide console/watchdog DoS.

- **Preconditions under Qubes defaults:**
  - Any unprivileged HVM or PVH qube with kernel execution; no privileges, no memory pages (`nr_extents = 0` suffices), no XSM exception needed.
  - `GRUB_CMDLINE_XEN_DEFAULT` in `qubes-anaconda/qubesos.conf:56` sets `console=none` and does not set `loglvl=`, leaving `xenlog_lower_thresh = 3` (un-ratelimited `XENLOG_DEFAULT`). Under default `console=none`, impact is `conring` flooding and `console_lock` contention; serial/VGA DoS requires a configured hardware console.

- **Decisive observation for a lab test:**
  - Issue repeated compat `XENMEM_exchange` hypercalls with `in.extent_order = 0`, `out.extent_order = 10`, `nr_extents = 0` from an unprivileged HVM/PVH qube and observe `xl dmesg` growing without rate limiting on every call (`Cannot translate compatibility mode XENMEM_exchange extents (0,10)`) and returning `-E2BIG`, even under default release `loglvl`/`guest_loglvl`.

- **Duplicate search:**
  - `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git log -L 187,202:xen/common/compat/memory.c` shows line 193 is unchanged since `b8a7efe852` (2007) and remains unfixed at upstream HEAD.
  - `xsa-history.tsv`: no XSA covers this `printk`.
  - `/srv/qubes-lab/tracker`: grep for `Cannot translate compatibility mode` / `compat_memory_op` / `XENMEM_exchange` returned zero prior findings for line 193.

- **Comparison with `r43`:**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/common/compat/memory.c:191-196`.

- **Variants:**
  - `xenidx.py query --tree r44 "compat hypercall printk without XENLOG_GUEST or XENMEM_exchange" -k 15` and `grep -rn 'printk(' /srv/lanes/xenwave/trees/r44/xen/common/compat/ /srv/lanes/xenwave/trees/r44/xen/arch/x86/x86_64/compat/`: checked all hits; `xen/common/compat/memory.c:193` is the **only** bare `printk()` in `xen/common/compat/` and `xen/arch/x86/x86_64/compat/` (the only other call, `compat/memory.c:686`, uses `gdprintk(XENLOG_ERR, ...)`).

- **Optional features/modes/parameters and Qubes defaults:**
  - `loglvl` / `guest_loglvl`: not set in `qubes-anaconda/qubesos.conf:56` (`GRUB_CMDLINE_XEN_DEFAULT="console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096"`), so Xen defaults to `XENLOG_LOWER_THRESHOLD = 3` (`xen/drivers/char/console.c:153`); guest cannot change it.
  - `console`: defaults to `console=none` (`qubes-anaconda/qubesos.conf:56`), which suppresses serial/VGA output while keeping `conring` and `console_lock` active; guest cannot change it.
  - `CONFIG_COMPAT=y`, `CONFIG_HVM=y`, `# CONFIG_DEBUG is not set`: set in `r44/xen/.config`; guest cannot change them.

- **Ratings:**
  - `defect: high` — Guest-reachable un-ratelimited host-loglevel `printk()` before privilege/order checks; should be `gdprintk(XENLOG_G_WARNING, ...)` or `gprintk(XENLOG_WARNING, ...)`.
  - `trigger under Qubes defaults: high` — Trivially reachable by any unprivileged HVM/PVH qube (`conring` flood + `console_lock` contention by default; serial stall if console enabled).

---

## LEAD X44-0130-03 | xen/common/compat/memory.c:36 | Compat get_reserved_device_memory omits nr==0 probe guard, breaking AMD IOMMU RDM queries and error handling

- **Path from attacker to line:**
  1. Any unprivileged HVM or PVH qube or driver domain on an AMD-Vi host executes `vmcall` / `vmmcall` in 32-bit, 16-bit, or real mode with `EAX = __HYPERVISOR_memory_op (12)`, `EBX = XENMEM_reserved_device_memory_map (27)`, `ECX = &map`.
  2. `vmx_vmexit_handler()` / `svm_vmexit_handler()` -> `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:174-175`) -> `hvm_memory_op()` (`hypercall.c:35`) -> `compat_memory_op()` (`xen/common/compat/memory.c:382-407`, no XSM/privilege check) -> `iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/iommu.c:678-690`) -> `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:694-768`) -> calls `func(0, 0, sbdf.sbdf, ctxt)` (`iommu_map.c:725`) and `func(0, 0, PCI_SBDF(seg, req).sbdf, ctxt)` (`iommu_map.c:733`) -> `get_reserved_device_memory()` (`xen/common/compat/memory.c:27-54`).

- **What the attacker controls and what goes wrong:**
  - The guest controls `grdm.map.flags` (`0` or `XENMEM_RDM_ALL`), `grdm.map.nr_entries`, `grdm.map.buffer` (valid or unmapped/read-only address), and `grdm.map.dev.pci.{seg,bus,devfn}`.
  - Quoted code (`xen/common/compat/memory.c:27-54`):
    ```c
    27: static int cf_check get_reserved_device_memory(
    28:     xen_pfn_t start, xen_ulong_t nr, u32 id, void *ctxt)
    29: {
    30:     struct get_reserved_device_memory *grdm = ctxt;
    31:     uint32_t sbdf = PCI_SBDF(grdm->map.dev.pci.seg, grdm->map.dev.pci.bus,
    32:                              grdm->map.dev.pci.devfn).sbdf;
    33:
    34:     if ( !(grdm->map.flags & XENMEM_RDM_ALL) && (sbdf != id) )
    35:         return 0;
    36:
    37:     if ( grdm->used_entries < grdm->map.nr_entries )
    38:     {
    39:         struct compat_reserved_device_memory rdm = {
    40:             .start_pfn = start, .nr_pages = nr
    41:         };
    42:
    43:         if ( rdm.start_pfn != start || rdm.nr_pages != nr )
    44:             return -ERANGE;
    45:
    46:         if ( __copy_to_compat_offset(grdm->map.buffer, grdm->used_entries,
    47:                                      &rdm, 1) )
    48:             return -EFAULT;
    49:     }
    50:
    51:     ++grdm->used_entries;
    52:
    53:     return 1;
    54: }
    ```
  - When commit `2209c36007` ("AMD/IOMMU: provide function backing XENMEM_reserved_device_memory_map") added the `func(0, 0, sbdf.sbdf, ctxt)` match-probe convention to `amd_iommu_get_reserved_device_memory()`, it added `if ( !nr ) return 1;` to native `xen/common/memory.c:1237-1238` but missed `xen/common/compat/memory.c:27-54`.
  - Consequences on AMD IOMMU hosts:
    - `shown`: Every `func(0, 0, sbdf.sbdf, ctxt)` probe at `iommu_map.c:725` (and alias probe at `:733`) writes a bogus `{start_pfn = 0, nr_pages = 0}` entry into guest memory (while `used_entries < nr_entries`) and increments `grdm->used_entries`, corrupting returned RDM tables and inflating `map.nr_entries` (up to 2x the count of IOMMU-backed BDFs, returning `-ENOBUFS`).
    - `shown`: Allows an unprivileged qube to probe host AMD IOMMU PCI device topology even when zero IVMD/exclusion regions exist: calling with `flags = 0` and any `(seg=0, bus, devfn)` returns `nr_entries >= 1` iff `ivrs_mappings[bdf].iommu` is non-NULL (or `pci_get_pdev` + `find_iommu_for_device` resolves an IOMMU), vs `nr_entries == 0` otherwise; calling with `flags = XENMEM_RDM_ALL` leaks the total count of IOMMU-backed BDFs and aliases.
    - `shown`: If the guest supplies `nr_entries > 0` and an unmapped/read-only `buffer`, `get_reserved_device_memory(0, 0, ...)` returns `-EFAULT` (-14). Because `amd_iommu_get_reserved_device_memory()` line 725 tests `if ( func(0, 0, sbdf.sbdf, ctxt) )` (treating `-EFAULT` as non-zero/truthy instead of checking `< 0`), `-EFAULT` is silently swallowed and execution continues across all `ivrs_bdf_entries` (performing repeated faulting HVM linear-address page walks on every IOMMU-backed BDF and `pcidevs_lock()` acquisitions on every `!iommu` BDF with no preemption).

- **Preconditions under Qubes defaults:**
  - Any unprivileged HVM or PVH qube on an AMD-Vi host running Qubes OS (`CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_COMPAT=y`, `CONFIG_HVM=y`, `iommu_enabled == true`, `# CONFIG_XSM is not set`).
  - Does not trigger on Intel VT-d hosts because `intel_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/vtd/dmar.c:1155-1181`) does not call `func` with `nr == 0`.
  - Could not establish the exact `ivrs_bdf_entries` count on a given AMD board from source alone (depends on the board's ACPI IVRS table, parsed by `amd_iommu_get_ivrs_dev_entries()` at `xen/drivers/passthrough/amd/iommu_acpi.c:1292-1297`).

- **Decisive observation for a lab test:**
  - On an AMD-Vi host (e.g., `amd1bm`), compare a 64-bit native call vs a 32-bit compat call to `XENMEM_reserved_device_memory_map` (`flags = XENMEM_RDM_ALL`, `nr_entries = 16`) from an unprivileged HVM/PVH qube: native returns only real IVMD/exclusion ranges (often `nr_entries = 0`), while compat writes `{start_pfn = 0, nr_pages = 0}` entries, reports inflated `nr_entries` matching IOMMU-backed BDF probes (or `-ENOBUFS`), and with a faulting `buffer` returns `0`/`-ENOBUFS` instead of `-EFAULT` when no real IVMD/exclusion entries exist.

- **Duplicate search:**
  - `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git log -L 27,54:xen/common/compat/memory.c` shows commits `54a71fe63b`, `991a06d71a`, `6e798501b3`, `9568438113`; commit `2209c36007` only patched `xen/common/memory.c`, leaving `compat/memory.c` unfixed at upstream HEAD.
  - `xsa-history.tsv`: no XSA covers this function.
  - `/srv/qubes-lab/tracker`: grep for `get_reserved_device_memory` found zero prior findings for the missing `if ( !nr ) return 1;` check.

- **Comparison with `r43`:**
  - Identical vulnerable code in `/srv/lanes/xenwave/trees/r43/xen/common/compat/memory.c:27-54`.

- **Variants:**
  - `xenidx.py similar r44:xen/common/compat/memory.c:get_reserved_device_memory -k 10`: checked native `xen/common/memory.c:1227-1254` (has `if ( !nr ) return 1;` at `:1237-1238`), `intel_iommu_get_reserved_device_memory` (`dmar.c:1155-1181`, never calls `func` with `nr == 0` and checks `rc < 0`), `amd_iommu_get_reserved_device_memory` (`iommu_map.c:694-768`, checks `if ( func(0, 0, ...) )` without `< 0` handling because it assumes `nr == 0` cannot fail), and `iommu_get_extra_reserved_device_memory` (`iommu.c:727-757`, `__init` only).

- **Optional features/modes/parameters and Qubes defaults:**
  - `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_COMPAT=y`, `CONFIG_HVM=y`: enabled in `r44/xen/.config`; guest cannot change.
  - `iommu_enabled`: enabled by default on VT-d / AMD-Vi hardware in Qubes OS (`qubes-anaconda/qubesos.conf:56` does not pass `iommu=off`, and Qubes requires IOMMU for PCI passthrough); guest cannot change.
  - Hardware dependency: requires AMD-Vi IOMMU (`amd_iommu_get_reserved_device_memory`).

- **Ratings:**
  - `defect: high` — Clear omission from commit `2209c36007` causing bogus `{0,0}` entries, inflated counts, host PCI BDF presence disclosure, and swallowed `-EFAULT` on AMD IOMMU.
  - `trigger under Qubes defaults: medium` — Reachable by any unprivileged HVM/PVH qube on AMD-Vi Qubes hosts (does not trigger on Intel VT-d hosts).

---

## LEAD X44-0130-04 | xen/common/compat/memory.c:382 | XENMEM_reserved_device_memory_map lacks XSM/privilege check, exposing firmware RMRR/IVRS data and unpreemptible AMD IOMMU pcidevs_lock scan

- **Path from attacker to line:**
  1. Any unprivileged HVM or PVH qube or driver domain invokes `vmcall` / `vmmcall` with `EAX = __HYPERVISOR_memory_op (12)`, `EBX = XENMEM_reserved_device_memory_map (27)`, `ECX = &map` (32-bit/compat path via `compat_memory_op()` at `xen/common/compat/memory.c:382-407`; identical missing check on 64-bit native path in `do_memory_op()` at `xen/common/memory.c:1995-2020`).
  2. `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:174-175`) -> `hvm_memory_op()` (`hypercall.c:35`, only blocks `XENMEM_machphys_mapping`) -> `compat_memory_op()` (`xen/common/compat/memory.c:382-407`) -> `iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/iommu.c:678-690`) -> `intel_iommu_get_reserved_device_memory()` (`dmar.c:1155-1181`) or `amd_iommu_get_reserved_device_memory()` (`amd/iommu_map.c:694-768`).

- **What the attacker controls and what goes wrong:**
  - The guest controls `grdm.map.{flags, nr_entries, buffer, dev.pci.{seg,bus,devfn}}`.
  - Quoted code (`xen/common/compat/memory.c:382-407`):
    ```c
    382: case XENMEM_reserved_device_memory_map:
    383: {
    384:     struct get_reserved_device_memory grdm;
    385:
    386:     if ( unlikely(start_extent) )
    387:         return -EINVAL;
    388:
    389:     if ( copy_from_guest(&grdm.map, arg, 1) ||
    390:          !compat_handle_okay(grdm.map.buffer, grdm.map.nr_entries) )
    391:         return -EFAULT;
    392:
    393:     if ( grdm.map.flags & ~XENMEM_RDM_ALL )
    394:         return -EINVAL;
    395:
    396:     grdm.used_entries = 0;
    397:     rc = iommu_get_reserved_device_memory(get_reserved_device_memory,
    398:                                           &grdm);
    ```
  - Although `XENMEM_reserved_device_memory_map` is declared inside `#if defined(__XEN__) || defined(__XEN_TOOLS__)` (`xen/include/public/memory.h:585-614`) specifically for the toolstack, neither `compat_memory_op()`, nor native `do_memory_op()` (`xen/common/memory.c:1995-2020`), nor `iommu_get_reserved_device_memory()` performs any XSM or `is_control_domain()` / `is_hardware_domain()` privilege check.
  - Consequences:
    - `shown`: Any unprivileged HVM/PVH qube can query host firmware reserved DMA physical address ranges (Intel ACPI RMRRs, AMD IVRS IVMDs / exclusion ranges, and any `iommu_add_extra_reserved_device_memory()` ranges such as xHCI DbC buffers at `xen/drivers/char/xhci-dbc.c:1443`) and probe which host PCI SBDFs own them.
    - `shown`: On AMD-Vi hosts, every call runs `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:702-765`), which loops `for ( bdf = 0; bdf < ivrs_bdf_entries; ++bdf )` with no `hypercall_preempt_check()`, acquiring and releasing global `pcidevs_lock()` (`iommu_map.c:715-717`) and calling `pci_get_pdev(NULL, sbdf)` for every non-IOMMU BDF in segment 0.
    - `inferred`: Tight looping of `XENMEM_reserved_device_memory_map` across vCPUs on an AMD-Vi host with large `ivrs_bdf_entries` (up to 65,536) can induce `pcidevs_lock()` contention and non-preemptible hypercall latency spikes (further worsened on the compat path by `LEAD X44-0130-03`).

- **Preconditions under Qubes defaults:**
  - Any unprivileged HVM or PVH qube on a Qubes host with IOMMU enabled (`CONFIG_HAS_PASSTHROUGH=y`, `iommu_enabled == true`, `# CONFIG_XSM is not set`).
  - The AMD `pcidevs_lock()` loop requires AMD-Vi hardware; the exact iteration count `ivrs_bdf_entries` depends on the system's ACPI IVRS table (could not be established generically from source).

- **Decisive observation for a lab test:**
  - From an unprivileged HVM/PVH qube (with zero PCI devices passed through), call `XENMEM_reserved_device_memory_map` with `flags = XENMEM_RDM_ALL` and observe it succeeding (returning `0` or `-ENOBUFS` with non-zero host RMRR/IVRS ranges instead of `-EPERM`), and on an AMD-Vi host measure per-call latency / `pcidevs_lock()` contention during repeated calls.

- **Duplicate search:**
  - `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git log -L 382,407:xen/common/compat/memory.c` shows commits `32e1380434`, `a66765eb06`, `9568438113`; no privilege check added at upstream HEAD.
  - `xsa-history.tsv`: no XSA covers this.
  - `/srv/qubes-lab/tracker`: `work/EXP-U19/covered-clean.md:73` and `work/XF44-0007/CHECKLIST.md:79` previously noted that native `xen/common/memory.c:1995-2020` lacks an XSM check and exposes static firmware RMRR/IVMD PFN ranges, but neither noted the unpreemptible AMD IOMMU `ivrs_bdf_entries` / `pcidevs_lock()` scan or the compat callback divergence (`LEAD X44-0130-03`).

- **Comparison with `r43`:**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/common/compat/memory.c:382-407` and `r43/xen/common/memory.c`.

- **Variants:**
  - `xenidx.py similar r44:xen/common/compat/memory.c:compat_memory_op -k 15`: native `do_memory_op()` (`xen/common/memory.c:1995-2020`) has the exact same missing privilege check on `XENMEM_reserved_device_memory_map`. All other tools-only memory ops (`XENMEM_claim_pages`, `XENMEM_acquire_resource`, `XENMEM_access_op`, `XENMEM_set_pod_target`, `XENMEM_get_pod_target`) enforce `XSM_PRIV` or `XSM_DM_PRIV`.

- **Optional features/modes/parameters and Qubes defaults:**
  - `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_COMPAT=y`, `CONFIG_HVM=y`, `# CONFIG_XSM is not set`: `r44/xen/.config`; guest cannot change.
  - `iommu_enabled`: enabled by default in Qubes OS (`qubes-anaconda/qubesos.conf:56`); guest cannot change.

- **Ratings:**
  - `defect: medium` — Tools-only hypercall (`__XEN_TOOLS__`) lacks an XSM/privilege check, leaking host firmware RMRR/IVRS/xHCI-DbC physical ranges and exposing an unpreemptible AMD `pcidevs_lock()` scan to unprivileged guests.
  - `trigger under Qubes defaults: high` — Reachable directly by any unprivileged HVM/PVH qube on Qubes defaults (AMD loop impact applies on AMD-Vi hosts).

---

## LEAD X44-0130-05 | xen/common/compat/memory.c:733 | Split compat XENMEM_exchange sets non-zero start_extent in cmd, failing subsequent batches with -EINVAL

- **Path from attacker to line:**
  1. Any 32-bit/16-bit/real-mode HVM or PVH guest calls `compat_memory_op(XENMEM_exchange, arg)` (`hvm_hypercall()` -> `hvm_memory_op()` -> `compat_memory_op()` at `xen/common/compat/memory.c:157-243, 545-594, 733-737`) with `in.nr_extents` larger than one xlat batch (e.g., `> 507` extents when `in.extent_order == out.extent_order == 0`).
  2. Batch 1 succeeds in `do_memory_op()` (`:481`), updates `start_extent` to `end_extent` (`>= 1`) at `:567`, writes `nr_exchanged` to guest `arg` (`:581`), executes `:733` (`cmd = op | (start_extent << MEMOP_EXTENT_SHIFT);`), and loops (`while (split > 0)`) or creates a continuation (`:735`).
  3. Batch 2 enters `case XENMEM_exchange:` (`:157-243`) without clearing the upper bits of `cmd` and calls `do_memory_op(cmd, nat.hnd)` (`:481`) -> `xen/common/memory.c:1634-1636`.

- **What the attacker controls and what goes wrong:**
  - The guest supplies `in.nr_extents > 507` (with valid guest GFNs and matching `out.nr_extents`, `domid = DOMID_SELF`).
  - Quoted code (`xen/common/compat/memory.c:187, 733-737` and `xen/common/memory.c:1634-1636`):
    ```c
    /* xen/common/compat/memory.c */
    187: start_extent = cmp.xchg.nr_exchanged;
    ...
    733: cmd = op | (start_extent << MEMOP_EXTENT_SHIFT);
    734: if ( split > 0 && hypercall_preempt_check() )
    735:     return hypercall_create_continuation(
    736:         __HYPERVISOR_memory_op, "ih", cmd, arg);
    737: } while ( split > 0 );

    /* xen/common/memory.c */
    1634: case XENMEM_exchange:
    1635:     if ( unlikely(start_extent) )
    1636:         return -EINVAL;
    ```
  - Consequences:
    - `shown`: Every split compat `XENMEM_exchange` (>507 extents for `order_delta == 0`) sets non-zero `start_extent` in `cmd` at `:733` and passes that `cmd` to `do_memory_op()` on batch 2, causing `xen/common/memory.c:1635` to unconditionally reject batch 2 with `-EINVAL` after batch 1 has already exchanged pages.
    - `shown`: Impact is functional and confined to the calling guest; no host crash, memory corruption, or cross-domain impact occurs.

- **Preconditions under Qubes defaults:**
  - Any 32-bit/16-bit/real-mode HVM or PVH qube invoking `XENMEM_exchange` on `DOMID_SELF` with `in.nr_extents` exceeding one xlat batch (`> 507` for order 0).

- **Decisive observation for a lab test:**
  - Invoke compat `XENMEM_exchange` on 508 valid guest pages (`in.extent_order = out.extent_order = 0`, `nr_exchanged = 0`) and observe the hypercall returning `-EINVAL` with `nr_exchanged == 507` instead of completing all 508 pages and returning `0`.

- **Duplicate search:**
  - `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git log -L 732,737:xen/common/compat/memory.c` shows commits `32e1380434` and `b8a7efe852`; unfixed at upstream HEAD.
  - `xsa-history.tsv`: no XSA covers this.
  - `/srv/qubes-lab/tracker`: grep for `compat_memory_op` and `XENMEM_exchange` returned zero prior records of this bug.

- **Comparison with `r43`:**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/common/compat/memory.c:187, 733-737`.

- **Variants:**
  - `xenidx.py similar r44:xen/common/compat/memory.c:compat_memory_op -k 15`: checked all other split cases in `compat_memory_op()`: `XENMEM_increase_reservation`/`decrease_reservation`/`populate_physmap` and `XENMEM_add_to_physmap_batch` expect `start_extent` encoded in `cmd`; `XENMEM_acquire_resource` explicitly clears `cmd &= MEMOP_CMD_MASK` at `:444` to avoid passing outer `start_extent` to `do_memory_op()`, which `XENMEM_exchange` fails to do.

- **Optional features/modes/parameters and Qubes defaults:**
  - `CONFIG_COMPAT=y`, `CONFIG_HVM=y`: enabled in `r44/xen/.config`; guest cannot change.

- **Ratings:**
  - `defect: high` — Unconditionally breaks every multi-batch compat `XENMEM_exchange` call.
  - `trigger under Qubes defaults: high` — Reachable by any 32-bit HVM/PVH qube (functional bug with guest-self impact only; not a host security issue).

---

## LEAD X44-0130-06 | xen/common/compat/memory.c:199 | Compat XENMEM_exchange end_extent += start_extent wraps 32-bit unsigned int near UINT_MAX

- **Path from attacker to line:**
  1. Any 32-bit/16-bit/real-mode HVM or PVH guest calls `compat_memory_op(XENMEM_exchange, arg)` (`hvm_hypercall()` -> `hvm_memory_op()` -> `compat_memory_op()` at `xen/common/compat/memory.c:157-243`).

- **What the attacker controls and what goes wrong:**
  - For HVM/PVH guests, `compat_handle_okay()` (`xen/include/xen/compat.h:96`) short-circuits to true under `paging_mode_external(current->domain)`. The guest can pass `in.extent_order = 0`, `out.extent_order = 0`, `in.nr_extents = out.nr_extents = UINT_MAX` (`0xffffffffU`), and `nr_exchanged` within 507 of `UINT_MAX` (e.g., `nr_exchanged = UINT_MAX` or `0xfffffffeU`).
  - Quoted code (`xen/common/compat/memory.c:187-201, 232-240`):
    ```c
    187: start_extent = cmp.xchg.nr_exchanged;
    188: end_extent = (COMPAT_ARG_XLAT_SIZE - sizeof(*nat.xchg)) /
    189:              (((1U << ABS(order_delta)) + 1) *
    190:               sizeof(*space));
    ...
    197: if ( order_delta > 0 )
    198:     end_extent <<= order_delta;
    199: end_extent += start_extent;
    200: if ( end_extent > cmp.xchg.in.nr_extents )
    201:     end_extent = cmp.xchg.in.nr_extents;
    ...
    232: if ( end_extent < cmp.xchg.in.nr_extents )
    233: {
    234:     nat.xchg->in.nr_extents = end_extent;
    ```
  - Before `:199`, `end_extent` is in `[1, 1014]` (507 for `order_delta == 0`). Adding `start_extent` (`unsigned int`) wraps modulo `2^32` to a small value `< 1014 < start_extent`, bypassing the clamp at `:200`. Lines `210-216` perform 0 copy iterations (`start_extent < end_extent` is false), and lines `232-239` overwrite `nat.xchg->in.nr_extents` with the wrapped small `end_extent` while `nat.xchg->nr_exchanged == start_extent`.
  - Consequences:
    - `shown`: Native `memory_exchange()` (`xen/common/memory.c:687`) catches `exch.nr_exchanged > exch.in.nr_extents` and returns `-EINVAL`, turning a valid no-op (`nr_exchanged == in.nr_extents == UINT_MAX`) or near-`UINT_MAX` request into `-EINVAL`.
    - `shown`: Safely bounded by `memory.c:687`; no out-of-bounds access, crash, or cross-domain impact occurs.

- **Preconditions under Qubes defaults:**
  - Any 32-bit/16-bit/real-mode HVM or PVH qube (`paging_mode_external(d) == true`).

- **Decisive observation for a lab test:**
  - Call compat `XENMEM_exchange` with `in.extent_order = out.extent_order = 0`, `in.nr_extents = out.nr_extents = nr_exchanged = 0xffffffffU` (`DOMID_SELF`) and observe `-EINVAL` instead of `0` (whereas native 64-bit `do_memory_op` returns `0` at `xen/common/memory.c:701-702`).

- **Duplicate search:**
  - `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git log -L 187,202:xen/common/compat/memory.c` shows `:199` unchanged since `b8a7efe852`; unfixed at upstream HEAD.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior XSA or finding.

- **Comparison with `r43`:**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/common/compat/memory.c:187-201`.

- **Variants:**
  - `xenidx.py similar r44:xen/common/compat/memory.c:compat_memory_op -k 15`: checked `end_extent = start_extent + ...` at `:110` (`XENMEM_*_reservation`: `start_extent` is 26-bit `cmd >> 6`, cannot overflow `unsigned int`) and `:287` (`XENMEM_add_to_physmap_batch`: `start_extent` is 26-bit, `limit = 510`, cannot overflow `unsigned int`). Only `XENMEM_exchange` takes a full 32-bit `start_extent = cmp.xchg.nr_exchanged`.

- **Optional features/modes/parameters and Qubes defaults:**
  - `CONFIG_COMPAT=y`, `CONFIG_HVM=y`: enabled in `r44/xen/.config`; guest cannot change.

- **Ratings:**
  - `defect: medium` — Real 32-bit unsigned integer wraparound in batch end calculation, safely caught downstream as `-EINVAL`.
  - `trigger under Qubes defaults: high` — Reachable by any 32-bit HVM/PVH qube (functional bug only, guest-self impact).

---

## LEAD X44-0130-07 | xen/common/compat/memory.c:531 | Continuation copy-out fault overwrites hypercall return/opcode rc instead of continuation cmd argument

- **Path from attacker to line:**
  1. Any 32-bit/16-bit/real-mode HVM or PVH guest calls `compat_memory_op(XENMEM_populate_physmap, arg)` (or `XENMEM_increase_reservation` on a non-translated domain / post-XSA-550) with `extent_start` residing in a read-only guest page (or concurrently unmapped by a second vCPU) and enough extents to trigger hypercall preemption inside `do_memory_op()`.
  2. `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:174-175`) -> `hvm_memory_op()` (`hypercall.c:35`) -> `compat_memory_op()` (`xen/common/compat/memory.c:96-155, 481, 496-501, 505-535`).

- **What the attacker controls and what goes wrong:**
  - For `XENMEM_populate_physmap`, `__copy_from_compat_offset()` (`:127`) reads `extent_start` successfully from a read-only guest page, `populate_physmap()` allocates pages and preempts (`args.preempted = 1`, `memory.c:1627-1630`), `hypercall_xlat_continuation()` (`:496`) translates `arg` and sets `split = -1`, and `__copy_to_compat_offset()` (`:517`) fails with write fault.
  - Quoted code (`xen/common/compat/memory.c:517-534`):
    ```c
    517: if ( __copy_to_compat_offset(cmp.rsrv.extent_start,
    518:                              start_extent, &pfn, 1) )
    519: {
    520:     if ( split >= 0 )
    521:     {
    522:         rc = start_extent;
    523:         split = 0;
    524:     }
    525:     else
    526:         /*
    527:          * Short of being able to cancel the continuation,
    528:          * force it to restart here; eventually we shall
    529:          * get out of this state.
    530:          */
    531:         rc = (start_extent << MEMOP_EXTENT_SHIFT) | op;
    532:     break;
    533: }
    ```
  - The comment states the intent is to force the continuation to restart at `start_extent`, which requires updating the continuation's `cmd` argument (`regs->ebx` or `mcs->compat_call.args[0]`, e.g., via `hypercall_create_continuation(__HYPERVISOR_memory_op, "ih", (start_extent << MEMOP_EXTENT_SHIFT) | op, arg)`). Instead, line 531 assigns `(start_extent << MEMOP_EXTENT_SHIFT) | op` to `rc`.
  - Consequences:
    - `shown`: Outside a multicall, `call_handlers_hvm32` (`xen/arch/x86/hvm/hypercall.c:175`) stores `rc` into `regs->eax`, while `curr->hcall_preempted` remains `true` so guest RIP is not advanced (`vmx.c:4613` / `svm.c:2919`). On VM-entry, the guest re-executes `vmcall`/`vmmcall` with a corrupted hypercall opcode `EAX = (start_extent << 6) | op` (for example `6` = `__HYPERVISOR_sched_op_compat` when `start_extent == 0, op == XENMEM_populate_physmap`, or `>= 64` -> `-ENOSYS`) while `EBX` still holds `(end_extent << 6) | op`.
    - `shown`: Inside a multicall (`xen/common/multicall.c:94-105`), `mcs->call.args[0]` still holds `(end_extent << 6) | op`, so the continuation resumes at `end_extent` rather than `start_extent`.
    - `shown`: Impact is confined to the calling guest's own vCPU state (the guest could invoke any hypercall directly anyway); no host crash or cross-domain security break.

- **Preconditions under Qubes defaults:**
  - Any 32-bit/16-bit/real-mode HVM or PVH qube invoking `XENMEM_populate_physmap` with a read-only `extent_start` page and a batch that gets preempted.

- **Decisive observation for a lab test:**
  - From a 32-bit HVM/PVH guest, invoke `XENMEM_populate_physmap` with `extent_start` in a read-only guest page and enough extents to hit preemption; observe the hypercall returning `-ENOSYS` (for `start_extent > 0`) or executing a wrong hypercall opcode (when `start_extent == 0`, `EAX = 6`) instead of restarting `__HYPERVISOR_memory_op` at `start_extent`.

- **Duplicate search:**
  - `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git log -L 508,535:xen/common/compat/memory.c` shows line 531 unchanged since `b8a7efe852`; unfixed at upstream HEAD.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior XSA or finding.

- **Comparison with `r43`:**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/common/compat/memory.c:517-534`.

- **Variants:**
  - `xenidx.py similar r44:xen/common/compat/memory.c:compat_memory_op -k 15`: checked `XENMEM_exchange` (`:586-591`, calls `domain_crash` when `split < 0` on copy-out fault) and `XENMEM_acquire_resource` (`:682-691`, calls `domain_crash` when `split < 0` on copy-out fault), and `compat_arch_memory_op` (`xen/arch/x86/x86_64/compat/mm.c:90-91`, calls `hypercall_cancel_continuation(current)`). None repeat the `rc = cmd` typo.

- **Optional features/modes/parameters and Qubes defaults:**
  - `CONFIG_COMPAT=y`, `CONFIG_HVM=y`: enabled in `r44/xen/.config`; guest cannot change.

- **Ratings:**
  - `defect: high` — Assigns `cmd` to `rc` instead of updating continuation registers, corrupting the resumed hypercall opcode `regs->eax`.
  - `trigger under Qubes defaults: medium` — Reachable by a 32-bit HVM/PVH guest on preemption with a read-only/unmapped `extent_start` page (guest-self impact only; not a host security issue).

---

## LEAD X44-0130-08 | xen/common/compat/memory.c:606 | Compat XENMEM_access_op never copies nat.mao->access back to guest on XENMEM_access_op_get_access

- **Path from attacker to line:**
  1. A 32-bit compat caller with `XSM_DM_PRIV` over a target domain with an active `vm_event_monitor` ring invokes `compat_memory_op(XENMEM_access_op, arg)` with `op = XENMEM_access_op_get_access`.
  2. `compat_memory_op()` (`xen/common/compat/memory.c:338-352`) translates `cmp.mao` into `nat.mao` in `COMPAT_ARG_XLAT_VIRT_BASE`, calls `do_memory_op()` (`:481`) -> `mem_access_memop()` (`xen/common/mem_access.c:90-110`), which writes `mao.access` into `nat.mao->access` via `__copy_field_to_guest(arg, &mao, access)` (`mem_access.c:107`), then returns to `compat_memory_op()` (`:606-607`).

- **What the attacker controls and what goes wrong:**
  - Quoted code (`xen/common/compat/memory.c:338-352, 606-607` and `xen/common/mem_access.c:106-107`):
    ```c
    /* xen/common/compat/memory.c */
    338: case XENMEM_access_op:
    339:     if ( copy_from_guest(&cmp.mao, arg, 1) )
    340:         return -EFAULT;
    ...
    347:     XLAT_mem_access_op(nat.mao, &cmp.mao);
    ...
    606: case XENMEM_access_op:
    607:     break;

    /* xen/common/mem_access.c */
    106: mao.access = access;
    107: rc = __copy_field_to_guest(arg, &mao, access) ? -EFAULT : 0;
    ```
  - Consequences:
    - `shown`: `mem_access_memop()` writes the queried `access` byte to `nat.mao->access` inside `COMPAT_ARG_XLAT_VIRT_BASE`, and `compat_memory_op()` never copies `nat.mao->access` back to the caller's `arg`, so 32-bit compat `XENMEM_access_op_get_access` always leaves the caller's `access` field unmodified despite returning `0`.
    - `shown`: Functional compat bug only; no memory corruption, host crash, or privilege escalation.

- **Preconditions under Qubes defaults:**
  - **Not reachable by untrusted qubes, PV64 stub domains, or driver domains under Qubes OS defaults:**
    - `mem_access_memop()` checks `rcu_lock_live_remote_domain_by_id()` (`mem_access.c:42`, rejects self), `xsm_mem_access(XSM_DM_PRIV, d)` (`mem_access.c:50`, rejects unprivileged domUs), and `vm_event_check_ring(d->vm_event_monitor)` (`mem_access.c:55`, returns `-ENODEV` because Qubes does not enable `vm_event_monitor` rings).
    - Qubes runs HVM stub domains as PV64 (`# CONFIG_PV32 is not set`), so stub domains use native `do_memory_op()`, not `compat_memory_op()`.

- **Decisive observation for a lab test:**
  - With a `vm_event_monitor` ring enabled on a target HVM domain and a privileged 32-bit compat caller, call `XENMEM_access_op_get_access` on a GFN whose access differs from the caller's pre-filled `mao.access` value and observe `rc == 0` with `mao.access` unchanged in caller memory.

- **Duplicate search:**
  - `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): `git log -L 600,608:xen/common/compat/memory.c` shows `case XENMEM_access_op: break;` unchanged since `1ef5056bd6`; unfixed at upstream HEAD.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior XSA or finding.

- **Comparison with `r43`:**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/common/compat/memory.c:338-352, 606-607`.

- **Variants:**
  - `xenidx.py similar r44:xen/common/compat/memory.c:compat_memory_op -k 15`: checked every other compat case with OUT fields (`XENMEM_get_vnumainfo` copies back at `:489, 613`; `XENMEM_exchange` copies back `nr_exchanged` at `:581`; `XENMEM_acquire_resource` copies back `nr_frames` at `:625`; `XENMEM_reserved_device_memory_map` copies back at `:403`; `compat_arch_memory_op` copies back `memory_map` at `compat/mm.c:62` and `pod_target` at `compat/mm.c:88`). Only `XENMEM_access_op` omits its OUT field copy-back.

- **Optional features/modes/parameters and Qubes defaults:**
  - `CONFIG_MEM_ACCESS=y` (`r44/xen/.config`), `# CONFIG_PV32 is not set` (`r44/xen/.config`), `d->vm_event_monitor` disabled by default (`qubes-core-admin` / `libxl` never configure a `vm_event_monitor` ring for qubes), stub domains are PV64 (`qubes-vmm-xen-stubdom-linux`); guest cannot change any of these.

- **Ratings:**
  - `defect: high` — Output field `mao.access` written to xlat buffer is unconditionally discarded on compat `XENMEM_access_op_get_access`.
  - `trigger under Qubes defaults: low` — Unreachable by untrusted qubes, driver domains, or PV64 stub domains under Qubes OS defaults.
