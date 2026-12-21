# Chunk X44-0125 Findings (`xen/arch/x86/mm/p2m.c:1499-2267`, tree `r44`)

## LEAD X44-0125-01 | xen/arch/x86/mm/p2m.c:2083 | xenmem_add_to_physmap_one() frees replaced RAM page via guest_remove_page() before deferred P2M TLB flush

- **Path from attacker to line:**
  - Hypercall `do_memory_op()` (`xen/common/memory.c:1714` for `XENMEM_add_to_physmap`, or `xen/common/memory.c:1759` for `XENMEM_add_to_physmap_batch`; also 32-bit `compat_memory_op()` in `xen/common/compat/memory.c`, or stub-domain `do_dm_op()` -> `dm_op()` `XEN_DMOP_relocate_memory` at `xen/arch/x86/hvm/dm.c:576`)
  - `xatp_permission_check()` (`xen/common/memory.c:1257-1263`)
  - `xenmem_add_to_physmap()` (`xen/common/memory.c:980,1031`) or `xenmem_add_to_physmap_batch()` (`xen/common/memory.c:1156`)
  - `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:1992-2126`) -> `get_gfn(d, gfn_x(gfn), &p2mt)` (`p2m.c:2062`) -> `guest_remove_page(d, gfn_x(gfn))` (`p2m.c:2083`) -> `put_gfn(d, gfn_x(gfn))` (`p2m.c:2095`).

- **What the attacker controls and what goes wrong:**
  The caller supplies `space` (`XENMAPSPACE_shared_info`, `XENMAPSPACE_grant_table`, or `XENMAPSPACE_gmfn`), `idx`, and destination `gfn` (`xatp.gpfn` or `xatpb.gpfns[extent]`) pointing to a GFN currently backed by an ordinary domain RAM page `prev_mfn` (`!is_special_page(mfn_to_page(prev_mfn))` and `!mfn_eq(mfn, prev_mfn)`).
  ```c
  /* xen/arch/x86/mm/p2m.c:2062-2095 */
      prev_mfn = get_gfn(d, gfn_x(gfn), &p2mt);
  ...
      if ( p2mt == p2m_mmio_direct )
          rc = -EPERM;
      else if ( mfn_valid(prev_mfn) )
      {
          if ( is_special_page(mfn_to_page(prev_mfn)) )
              /* Special pages are simply unhooked from this phys slot. */
              rc = p2m_remove_page(d, gfn, prev_mfn, PAGE_ORDER_4K);
          else if ( !mfn_eq(mfn, prev_mfn) )
              /* Normal domain memory is freed, to avoid leaking memory. */
              rc = guest_remove_page(d, gfn_x(gfn));
      }
  ...
   put_all:
      put_gfn(d, gfn_x(gfn));
  ```
  `get_gfn()` at line 2062 (and `get_gfn_unshare()` at line 2022 for `XENMAPSPACE_gmfn`) acquires `p2m_lock(p2m)` (`xen/arch/x86/mm/mm-locks.h:314-321`), incrementing `p2m->defer_flush`. Inside `guest_remove_page()` (`xen/common/memory.c:429-564`), `guest_physmap_remove_page()` clears the P2M PTE, and because `p2m->defer_flush > 0`, `ept_sync_domain()` (`xen/arch/x86/mm/p2m-ept.c:1279-1283`) and NPT `p2m_pt` deferred flush only set `p2m->need_flush = 1` instead of flushing the EPT/NPT TLBs. Because `xenmem_add_to_physmap_one()` takes no extra reference on `mfn_to_page(prev_mfn)` (and `r44`'s `guest_remove_page()` also calls `put_page_alloc_ref(page)` and `put_page(page)` before `put_gfn()`), `prev_mfn`'s reference count drops to zero and `free_domheap_pages()` returns `prev_mfn` to Xen's heap while `p2m->defer_flush` is still non-zero:
  - **Premature page free before P2M TLB shootdown (`shown`):** `prev_mfn` is freed into Xen's domain heap at line 2083 before `put_gfn()` at line 2095 (or line 2105 for `XENMAPSPACE_gmfn`) decrements `p2m->defer_flush` to `0` and runs `p2m_unlock_and_tlb_flush()`.
  - **Cross-vCPU stale EPT/NPT TLB read/write to freed and reallocated host page (`inferred`):** While the hypercall executes between `guest_remove_page()` and `p2m_unlock_and_tlb_flush()`, another active vCPU of `d` on a sibling physical CPU can continue reading or writing `prev_mfn` through an unflushed EPT/NPT translation after another CPU reallocates `prev_mfn`.
  - **Failure to unshare `prev_mfn` (`shown`, not reachable in Qubes):** Line 2062 calls `get_gfn()` rather than `get_gfn_unshare()`, though `CONFIG_MEM_SHARING` is disabled in Qubes `xen/.config`.

- **Preconditions under Qubes defaults:**
  - Any HVM or PVH qube (`paging_mode_translate(d) == true`, default for all Qubes AppVMs, ServiceVMs, `sys-net`, and `sys-usb`) calling `XENMEM_add_to_physmap` or `XENMEM_add_to_physmap_batch` on `DOMID_SELF` (`xsm_add_to_physmap(XSM_TARGET)` succeeds under dummy XSM), or a PV64 stub domain calling it (or `XEN_DMOP_relocate_memory`) on its target HVM qube. Observing stale EPT/NPT access concurrently requires at least 2 vCPUs running in the target qube (standard Qubes AppVMs default to `vcpus = 2`).
  - Nothing required for reachability remained unestablished.

- **Decisive observation for a lab test:**
  Under an instrumented `r44` hypervisor (or breakpoint/tracepoint in `free_domheap_pages()` and `p2m_unlock_and_tlb_flush()`), invoking `XENMEM_add_to_physmap` (`XENMAPSPACE_shared_info` or `XENMAPSPACE_gmfn`) on a populated RAM GFN of a PVH or HVM qube shows `free_domheap_pages()` executing on `prev_mfn` while `p2m_get_hostp2m(d)->defer_flush >= 1` and `p2m->need_flush == 1`, strictly before `ept_tlb_flush()` / `hap` P2M TLB shootdown runs.

- **Duplicate search:**
  - **Upstream newest tree (`work/xen.git` `staging` `4d908c5ec8` / `stable-4.22` `59e7e39179`):** Fixed after `RELEASE-4.22.0` by `XSA-535` (`CVE-2026-119782`, `staging` commit `a644c78e9740`, `stable-4.22` commit `0a05320b0a`, paired with `guest_remove_page()` ordering commit `6019959aec` / `0b46235b8e`). Not yet merged into `QubesOS/qubes-vmm-xen` `main` (`9b0525df4bcc`) or `QubesOS/xen` `dev-qubes` (`5e529e4e7b`).
  - **`xsa-history.tsv`:** Listed as `XSA-535:a644c78e9740(+15)`.
  - **Tracker (`/srv/qubes-lab/tracker`):** Documented as a known R4.4 `rdevel` packaging gap in `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/README.md` (lines 3, 19, 30) and `proofs/xenproject__xen__4.22-guest-reachable-source-review/per-file-verdicts.md:86`.

- **Comparison with `r43`:**
  **Fixed in `r43`.** `qubes-vmm-xen` `release4.3` (`4.19.6-9`) applies `0507-xsa535-1.patch` and `0508-xsa535-2.patch`: `r43:xen/arch/x86/mm/p2m.c:2059,2085-2094,2136-2137` uses `get_gfn_unshare()`, takes `get_page(prev_page, d)` before `guest_remove_page()`, and calls `put_page(prev_page)` after all `put_gfn()` calls.

- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/mm/p2m.c:xenmem_add_to_physmap_one` and `query "remove previously mapped page with guest_remove_page while holding get_gfn p2m lock"`:
    - `xen/arch/x86/mm/p2m.c:p2m_add_foreign` (`1903-1990`, similar rank 5): **Same defect present in `r44`** (`p2m.c:1951,1959,1980`); reported separately as `LEAD X44-0125-02`.
    - `xen/common/memory.c:guest_remove_page` (`429-564`, similar rank 7, query rank 1): **Related XSA-535 part 1 defect in `r44`** (outside this chunk): calls `put_page_alloc_ref(page)` and `put_page(page)` before `put_gfn(d, gmfn)` (`CVE-2026-119781`, `6019959aec`).
    - `xen/common/memory.c:xenmem_add_to_physmap` (`959-1098`, similar rank 4): clean wrt P2M lock (does not hold `p2m_lock` across `xenmem_add_to_physmap_one`, though missing `XSA-537` full IOTLB flush outside this chunk).
    - `xen/arch/x86/mm/p2m.c:p2m_add_page` (`623-812`, similar rank 2) and `p2m_remove_page` (`603-620`, similar rank 11, query rank 3): unmap/overwrite P2M entries without freeing domain RAM pages (save for `p2m_entry_modify` on `p2m_map_foreign`; see `X44-0125-03` and `X44-0125-05`).
    - `xen/arch/x86/mm/physmap.c:clear_identity_p2m_entry` (`82-92`, query rank 11) and `xen/arch/x86/hvm/hvm.c:hvm_unmap_guest_frame` (`2763-2795`, query rank 5): clean; `clear_identity_p2m_entry` only clears `p2m_mmio_direct`, and `hvm_unmap_guest_frame` releases permanent Xen mappings after unmapping VA before `put_page`.

- **Optional features / parameters and Qubes defaults:**
  - `paging_mode_translate(d)` / HAP (`virt_mode`): Qubes OS defaults to `pvh` for AppVMs/ServiceVMs and `hvm` for `sys-net`/`sys-usb` (`qubes-core-admin` `templates/libvirt/xen.xml:38-55`), both of which enable `paging_mode_translate(d)` and HAP (`ept` on Intel, `p2m_pt` NPT on AMD). Guests cannot change `virt_mode`.
  - Guest vCPU count (`vm.vcpus`): defaults to `2` for standard Qubes AppVMs (`templates/libvirt/xen.xml:20`); guests cannot raise `max_vcpus`.

- **Ratings:**
  - `defect: high` — `guest_remove_page()` drops the final reference on `prev_mfn` and frees it to Xen's heap while `p2m->defer_flush > 0` suppresses the P2M TLB flush (`CVE-2026-119782` / `XSA-535`).
  - `trigger under Qubes defaults: high` — Every default multi-vCPU HVM or PVH qube on Qubes OS R4.4 (`r44`) can invoke `XENMEM_add_to_physmap` on its own populated RAM GFNs with no special privileges or non-default options.

---

## LEAD X44-0125-02 | xen/arch/x86/mm/p2m.c:1959 | p2m_add_foreign() frees replaced target RAM page via guest_remove_page() before deferred P2M TLB flush

- **Path from attacker to line:**
  - Hypercall `do_memory_op()` `XENMEM_add_to_physmap_batch` (`xen/common/memory.c:1759`; also `compat_memory_op()`)
  - `xatp_permission_check(d)` (`xen/common/memory.c:1257`)
  - `xenmem_add_to_physmap_batch()` (`xen/common/memory.c:1156`, `space == XENMAPSPACE_gmfn_foreign`)
  - `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2042`)
  - `p2m_add_foreign(d, idx, gfn_x(gfn), extra.foreign_domid)` (`xen/arch/x86/mm/p2m.c:1903-1990`) -> `get_gfn(tdom, gpfn, &p2mt_prev)` (`p2m.c:1951`) -> `guest_remove_page(tdom, gpfn)` (`p2m.c:1959`) -> `put_gfn(tdom, gpfn)` (`p2m.c:1980`).

- **What the attacker controls and what goes wrong:**
  A caller privileged over `fdom` (`xsm_map_gmfn_foreign(XSM_TARGET, tdom, fdom)`) supplies `foreigndom`, foreign GFN `fgfn` (`idx`), and destination GFN `gpfn` in translated domain `tdom`, where `gpfn` currently maps a normal RAM page `prev_mfn` of `tdom` (`!is_special_page(mfn_to_page(prev_mfn))`):
  ```c
  /* xen/arch/x86/mm/p2m.c:1951-1981 */
      prev_mfn = get_gfn(tdom, gpfn, &p2mt_prev);
      if ( mfn_valid(prev_mfn) )
      {
          if ( is_special_page(mfn_to_page(prev_mfn)) )
              /* Special pages are simply unhooked from this phys slot */
              rc = p2m_remove_page(tdom, _gfn(gpfn), prev_mfn, 0);
          else
              /* Normal domain memory is freed, to avoid leaking memory. */
              rc = guest_remove_page(tdom, gpfn);
          if ( rc )
              goto put_both;
      }
      rc = set_foreign_p2m_entry(tdom, fdom, gpfn, mfn);
  ...
   put_both:
      put_gfn(tdom, gpfn);
  ```
  - **Premature page free before P2M TLB shootdown (`shown`):** `get_gfn(tdom, gpfn, &p2mt_prev)` at line 1951 acquires `tdom`'s `p2m_lock` (`defer_flush == 1`). `guest_remove_page(tdom, gpfn)` at line 1959 frees `prev_mfn` to Xen's domain heap without an extra `get_page(prev_page, tdom)` reference, while the EPT/NPT TLB flush is deferred until `put_gfn(tdom, gpfn)` at line 1980 (after `set_foreign_p2m_entry()` also runs).
  - **Cross-vCPU stale EPT/NPT TLB access to freed page (`inferred`):** Another vCPU of `tdom` can access `prev_mfn` via a cached EPT/NPT translation during the window between `guest_remove_page()` and `put_gfn()`.

- **Preconditions under Qubes defaults:**
  - `tdom` must satisfy `paging_mode_translate(tdom)` (`xen/common/memory.c:1257`), `arch_acquire_resource_check(tdom)` (`xen/arch/x86/mm/p2m-basic.c:213-227`, true when `HVM_PARAM_ALTP2M == XEN_ALTP2M_disabled` and `!nestedhvm_enabled(tdom)`), `tdom != fdom` (`p2m.c:1924`), and `xsm_map_gmfn_foreign(XSM_TARGET, tdom, fdom) == 0` (`p2m.c:1928`).
  - Under Qubes OS defaults (dummy XSM, `xen/include/xsm/dummy.h:541-546`), `xsm_default_action(XSM_TARGET, tdom, fdom)` with `tdom != fdom` holds only when `is_control_domain(tdom)` (dom0) or `tdom->target == fdom` (`tdom` is `fdom`'s device-model stub domain). Because Qubes runs PV64 dom0 and PV64 stub domains (`libxl_dm.c:2070,2082`, `!paging_mode_translate`), neither satisfies `paging_mode_translate(tdom)` under Qubes defaults; a PVH stub domain (or PVH dom0, which is trusted) is required.

- **Decisive observation for a lab test:**
  With a PVH stub domain configured for an HVM qube on an `r44` hypervisor, invoking `XENMEM_add_to_physmap_batch` (`XENMAPSPACE_gmfn_foreign`) onto an already-populated RAM GFN of the PVH stub domain triggers `free_domheap_pages()` on `prev_mfn` while `p2m_get_hostp2m(tdom)->defer_flush == 1`, before `put_gfn()` flushes `tdom`'s P2M TLB.

- **Duplicate search:**
  - **Upstream newest tree (`work/xen.git` `staging` `4d908c5ec8` / `stable-4.22` `59e7e39179`):** Fixed after `RELEASE-4.22.0` by `XSA-535` (`CVE-2026-119783`, `staging` commit `768deeb73ee9`, `stable-4.22` commit `b08314b6c1`). Absent from `QubesOS/qubes-vmm-xen` `main` (`9b0525df4bcc`) and `QubesOS/xen` `dev-qubes` (`5e529e4e7b`).
  - **`xsa-history.tsv`:** Covered under `XSA-535` (`a644c78e9740(+15)`).
  - **Tracker (`/srv/qubes-lab/tracker`):** Listed in `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/patches/qubes-vmm-xen-main-apply-xsa524-525-535-543.patch:655` and `stable-4.22-comparison-2026-12-15/stable-4.22-detail.txt:103`.

- **Comparison with `r43`:**
  **Fixed in `r43`.** `qubes-vmm-xen` `release4.3` applies `0509-xsa535-3.patch` (`r43:xen/arch/x86/mm/p2m.c:1926-1952,1972-1973`).

- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/mm/p2m.c:p2m_add_foreign` and `query "remove previously mapped page with guest_remove_page while holding get_gfn p2m lock"`:
    - `xen/arch/x86/mm/p2m.c:xenmem_add_to_physmap_one` (`1992-2126`, similar rank 4, query rank 8): same defect (`LEAD X44-0125-01`).
    - `xen/arch/x86/mm/p2m.c:set_foreign_p2m_entry` (`1175-1182`, similar rank 2): delegates to `set_typed_p2m_entry()`, which refuses non-invalid existing P2M entries via `domain_crash()` instead of calling `guest_remove_page()`.
    - `xen/arch/x86/hvm/emulate.c:hwdom_fixup_p2m` (`168-209`, similar rank 7): hardware-domain-only (`is_hardware_domain(currd)`).

- **Optional features / parameters and Qubes defaults:**
  - Stub-domain virtualization mode (`dm_config->c_info.type`): hardcoded to `LIBXL_DOMAIN_TYPE_PV` in `tools/libs/light/libxl_dm.c:2070,2082` (verified in `r44` and Qubes `qubes-vmm-xen-stubdom-linux`); guests and stub domains cannot change their domain type.
  - XSM Flask (`CONFIG_XSM_FLASK`): disabled in Qubes `xen/.config` (dummy XSM active); even if Flask were enabled, a PV64 stub domain still fails `paging_mode_translate(tdom)`.

- **Ratings:**
  - `defect: high` — `guest_remove_page()` frees `prev_mfn` while `tdom`'s `p2m_lock` suppresses the P2M TLB flush (`CVE-2026-119783` / `XSA-535`).
  - `trigger under Qubes defaults: low` — Requires a translated domain (`paging_mode_translate(tdom)`) with `XSM_TARGET` over another domain (`tdom != fdom`), whereas Qubes OS defaults use PV64 stub domains and PV64 dom0.

---

## LEAD X44-0125-03 | xen/arch/x86/mm/p2m.c:2074 | xenmem_add_to_physmap_one() and p2m_add_foreign() allow overwriting special P2M entry types (grant and foreign mappings)

- **Path from attacker to line:**
  - Site 1 (`xenmem_add_to_physmap_one`): `do_memory_op()` (`XENMEM_add_to_physmap` / `XENMEM_add_to_physmap_batch`, `xen/common/memory.c:1714,1759`) -> `xenmem_add_to_physmap*()` (`memory.c:980,1031,1156`) -> `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2074-2084`) -> `p2m_remove_page()` (`p2m.c:2080`) or `guest_remove_page()` (`p2m.c:2083`).
  - Site 2 (`p2m_add_foreign`): `do_memory_op()` `XENMEM_add_to_physmap_batch` (`memory.c:1759`) -> `xenmem_add_to_physmap_batch()` (`memory.c:1156`) -> `xenmem_add_to_physmap_one()` (`p2m.c:2042`) -> `p2m_add_foreign()` (`xen/arch/x86/mm/p2m.c:1951-1962`) -> `p2m_remove_page()` (`p2m.c:1956`).

- **What the attacker controls and what goes wrong:**
  Unlike `p2m_add_page()` (`xen/arch/x86/mm/p2m.c:687`, which rejects all `p2m_is_special(ot)` types: `p2m_grant_map_rw`, `p2m_grant_map_ro`, `p2m_map_foreign`, and `p2m_mmio_direct`), `xenmem_add_to_physmap_one()` only rejects `p2mt == p2m_mmio_direct` at line 2074, and `p2m_add_foreign()` checks no P2M type on `p2mt_prev` at line 1952:
  ```c
  /* xen/arch/x86/mm/p2m.c:2074-2084 */
      if ( p2mt == p2m_mmio_direct )
          rc = -EPERM;
      else if ( mfn_valid(prev_mfn) )
      {
          if ( is_special_page(mfn_to_page(prev_mfn)) )
              /* Special pages are simply unhooked from this phys slot. */
              rc = p2m_remove_page(d, gfn, prev_mfn, PAGE_ORDER_4K);
          else if ( !mfn_eq(mfn, prev_mfn) )
              /* Normal domain memory is freed, to avoid leaking memory. */
              rc = guest_remove_page(d, gfn_x(gfn));
      }
  ```
  - **Hypervisor `ASSERT_UNREACHABLE()` crash (debug) or `-EILSEQ` (release) on `p2m_map_foreign` IOREQ pages (`shown` on `r44`; premature page free before TLB flush on `r43`):** If a translated stub domain creates an IOREQ server on its target HVM guest, maps an IOREQ server page (`PGC_extra` set, so `is_special_page()` is true) into its own P2M via `XENMEM_acquire_resource` (creating a `p2m_map_foreign` entry), destroys the IOREQ server (leaving the `p2m_map_foreign` entry as the sole remaining reference on the `PGC_extra` page: `count_info == PGC_extra | 1`, `PGC_allocated` clear), and then calls `XENMEM_add_to_physmap*` over that GFN, line 2080 (or `1956`) calls `p2m_remove_page(d, gfn, prev_mfn, 0)` while `p2m_lock` is held without an extra page reference. `p2m_remove_entry()` (`p2m.c:555` `p2m_is_any_ram(t)` includes `p2m_map_foreign`) calls `p2m_set_entry(..., p2m_invalid)` -> `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1101`), where `(ci & PGC_count_mask) <= (ci & PGC_allocated ? 2 : 1)` (`1 <= 1`) triggers `ASSERT_UNREACHABLE()` on debug builds and returns `-EILSEQ` on release builds (and on `r43`, which lacks `ac607edc2e`, frees the page before P2M/IOMMU TLBs are flushed).
  - **Orphaned host grant mapping in `maptrack` (`shown`):** Any HVM or PVH qube `d` that maps a grant at `gfn` (`p2mt` is `p2m_grant_map_rw` or `p2m_grant_map_ro`) where `prev_mfn` satisfies `is_special_page()` (or `page_get_owner(prev_mfn) == d`, such as a self-grant of `d`'s own RAM page) can overwrite `gfn` via `XENMEM_add_to_physmap`: `p2m_remove_entry()` clears `gfn` to `p2m_invalid` (`p2m_is_any_ram(t)` is true for `P2M_GRANT_TYPES`) and `p2m_add_page()` installs the new mapping at `gfn`, causing subsequent `GNTTABOP_unmap_grant_ref` -> `replace_grant_p2m_mapping()` (`xen/arch/x86/hvm/grant_table.c:49`, `!p2m_is_grant(type)`) to fail with `GNTST_general_error` until domain teardown (self-inflicted pin of a grant `d` already holds).

- **Preconditions under Qubes defaults:**
  - The self-grant / grant-slot overwrite path in `xenmem_add_to_physmap_one()` is reachable by any default HVM or PVH qube (`XSM_TARGET` on `DOMID_SELF`), but only strands a grant handle already granted to that qube.
  - The `p2m_map_foreign` IOREQ-page path requires a translated domain (`paging_mode_translate(d)`) with `XSM_DM_PRIV` over another HVM domain to call `XENMEM_acquire_resource` (`xen/common/memory.c:1509` -> `set_foreign_p2m_entry()`). Qubes OS defaults use PV64 stub domains (`!paging_mode_translate`), which receive MFNs rather than `p2m_map_foreign` entries in `acquire_resource()`.

- **Decisive observation for a lab test:**
  1. On a default PVH qube (`r44`), mapping a self-grant of one of its own RAM pages at `gfn` via `GNTTABOP_map_grant_ref` and calling `XENMEM_add_to_physmap` (`XENMAPSPACE_shared_info`, `gpfn = gfn`) returns `0` instead of `-EPERM` (whereas patched Xen `4565af2182` returns `-EPERM`), after which `GNTTABOP_unmap_grant_ref` at `gfn` fails with `GNTST_general_error`.
  2. With a PVH stub domain, mapping an IOREQ server frame via `XENMEM_acquire_resource`, destroying the IOREQ server, and calling `XENMEM_add_to_physmap` at that GFN triggers `ASSERT_UNREACHABLE()` at `asm/p2m.h:1104` on debug builds or returns `-EILSEQ` (`-84`) instead of `-EPERM` on release builds.

- **Duplicate search:**
  - **Upstream newest tree (`work/xen.git` `staging` `4d908c5ec8` / `stable-4.22` `59e7e39179`):** Fixed after `RELEASE-4.22.0` (no XSA) by commit `4565af21821a` (`staging`) / `8d8d8662dd` (`stable-4.22`), *"x86/mm: prevent replacing special p2m entries"*. Absent from `QubesOS/qubes-vmm-xen` `main` (`9b0525df4bcc`) and `QubesOS/xen` `dev-qubes` (`5e529e4e7b`).
  - **`xsa-history.tsv`:** Not an XSA (`4565af21821a` was committed without an XSA).
  - **Tracker (`/srv/qubes-lab/tracker`):** Recorded in `verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md:32`, `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/stable-4.22-detail.txt:104`, and `work/EXP-U68/covered-clean.md:40` (`EXP-U68-N1`).

- **Comparison with `r43`:**
  **Present in `r43` (with worse impact when triggered by a translated stub domain).** `r43:xen/arch/x86/mm/p2m.c:1933-1952,2076-2095` also lacks `4565af21821a`, and because `r43` lacks `ac607edc2e`'s reference-count guard in `p2m_entry_modify()`, overwriting a `p2m_map_foreign` IOREQ page in `r43` drops the final page reference and frees the page before P2M and IOMMU TLB flushes complete.

- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/mm/p2m.c:xenmem_add_to_physmap_one` and `query "check p2m_is_special or is_special_page before removing or replacing p2m entry"`:
    - `xen/arch/x86/mm/p2m.c:p2m_add_page` (`687`, similar rank 2): clean; checks `if ( p2m_is_special(ot) )` and crashes `d` with `-EPERM`.
    - `xen/arch/x86/mm/p2m.c:set_typed_p2m_entry` (`1084`, via `set_foreign_p2m_entry`): clean; checks `if ( p2m_is_special(ot) )` and refuses non-identical replacements with `domain_crash(d)` and `-EPERM`.
    - `xen/arch/x86/mm/p2m.c:p2m_change_type_one` (`829`, query rank 12): clean; `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))` and only updates entries where `pt == ot`.
    - `xen/common/memory.c:guest_remove_page` (`472`, similar rank 7): only checks `p2mt == p2m_mmio_direct` before `get_page(page, d)`, which upstream hardened separately in staging commit `1c07278d90` (*"xen/mm: refuse to deal with special pages in guest_remove_page()"*, outside this chunk).

- **Optional features / parameters and Qubes defaults:**
  - Stub-domain virtualization mode: PV64 (`LIBXL_DOMAIN_TYPE_PV` in `tools/libs/light/libxl_dm.c:2070,2082`); cannot be changed by guest or stub domain.

- **Ratings:**
  - `defect: high` — Missing `p2m_is_special()` check violates P2M type invariants across `xenmem_add_to_physmap_one()` and `p2m_add_foreign()`, hitting `ASSERT_UNREACHABLE()` / `-EILSEQ` on `r44` (and pre-flush UAF on `r43`) for `p2m_map_foreign` special pages.
  - `trigger under Qubes defaults: low` — Triggering the cross-boundary `p2m_map_foreign` bug requires a translated (`PVH`/`HVM`) stub domain, whereas Qubes OS defaults run all stub domains as PV64 (the self-grant overwrite reachable by default HVM/PVH qubes only strands the caller's own grant mapping).

---

## LEAD X44-0125-04 | xen/arch/x86/mm/p2m.c:2022 | xenmem_add_to_physmap_one() moves grant-table v2 status frames via XENMAPSPACE_gmfn without grant_write_lock

- **Path from attacker to line:**
  - Hypercall `do_memory_op()` (`XENMEM_add_to_physmap` or `XENMEM_add_to_physmap_batch`, `xen/common/memory.c:1714,1759`; or `XEN_DMOP_relocate_memory`, `xen/arch/x86/hvm/dm.c:576`)
  - `xenmem_add_to_physmap()` (`xen/common/memory.c:980,1031`, including `XENMAPSPACE_gmfn_range` which passes `XENMAPSPACE_gmfn`) or `xenmem_add_to_physmap_batch()` (`memory.c:1156`, `space == XENMAPSPACE_gmfn`)
  - `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2019-2039,2065-2092`) -> `p2m_remove_page(d, _gfn(old_gfn), mfn, PAGE_ORDER_4K)` (`p2m.c:2088`) and `p2m_add_page(d, gfn, mfn, PAGE_ORDER_4K, p2m_ram_rw)` (`p2m.c:2092`).

- **What the attacker controls and what goes wrong:**
  In `XSA-486` (`02708d3b51b0`), `XENMAPSPACE_grant_table` (`p2m.c:2013-2017,2113-2119`) was changed to hold `grant_write_lock(d->grant_table)` via `gnttab_map_frame_begin()` / `gnttab_map_frame_end()` while mapping a grant frame into the P2M. However, once a grant-table v2 status frame (`PGC_xen_heap` page owned by `d`) is mapped in `d`'s P2M with type `p2m_ram_rw`, the guest can pass its current GFN as `idx` (`gmfn`) with `space = XENMAPSPACE_gmfn` and a new destination `gfn`:
  ```c
  /* xen/arch/x86/mm/p2m.c:2019-2038, 2086-2092 */
      case XENMAPSPACE_gmfn:
      {
          gmfn = idx;
          mfn = get_gfn_unshare(d, gmfn, &p2mt);
          if ( p2mt != p2m_ram_rw && p2mt != p2m_ram_logdirty )
          {
              put_gfn(d, gmfn);
              return p2m_is_shared(p2mt) ? -ENOMEM : -EACCES;
          }
          page = get_page_from_mfn(mfn, d);
          if ( unlikely(!page) )
              mfn = INVALID_MFN;
          break;
      }
  ...
      /* Unmap from old location, if any. */
      if ( !rc && old_gfn != INVALID_M2P_ENTRY && !gfn_eq(_gfn(old_gfn), gfn) )
          rc = p2m_remove_page(d, _gfn(old_gfn), mfn, PAGE_ORDER_4K);

      /* Map at new location. */
      if ( !rc )
          rc = p2m_add_page(d, gfn, mfn, PAGE_ORDER_4K, p2m_ram_rw);
  ```
  `XENMAPSPACE_gmfn` does **not** acquire `grant_write_lock(d->grant_table)`:
  - **Race with `gnttab_unpopulate_status_frames()` freeing Xen-heap status frames still mapped or being mapped RW in P2M (`shown` in `p2m.c` + `xen/common/grant_table.c:1846-1914`):** On another vCPU, `GNTTABOP_set_version` (`2 -> 1`) holds `grant_write_lock(gt)` (but not `p2m_lock`) and reads `gfn = mfn_to_gfn(d, mfn)` from the M2P table. `p2m_remove_entry()` (`p2m.c:571`, called by `p2m_remove_page()` at line 2088) sets the status frame's M2P entry to `INVALID_M2P_ENTRY` before clearing the P2M entry and before `put_gfn()` flushes the P2M TLB; similarly, if `p2m_add_page()` (`p2m.c:703,751`) clears a target GFN's M2P entry to `INVALID_M2P_ENTRY` and then fails during alias removal, it returns without restoring the M2P entry while leaving the P2M entry intact. When `gnttab_unpopulate_status_frames()` sees `INVALID_M2P_ENTRY` (and after `put_page(page)` drops the temporary reference from line 2035), it skips `guest_physmap_remove_page()` and calls `free_xenheap_page(gt->status[i])`, leaving a freed Xen-heap page mapped read-write in the guest's P2M (or with stale unflushed EPT/NPT TLB entries).

- **Preconditions under Qubes defaults:**
  - Reachable by any multi-vCPU HVM or PVH qube **only if** grant-table v2 is enabled (`opt_gnttab_max_version >= 2`).
  - Under Qubes OS defaults, `qubes-vmm-xen` applies `1015-gnttab-disable-grant-tables-v2-by-default.patch`, setting `opt_gnttab_max_version = 1`, so `GNTTABOP_set_version` to version 2 is rejected unless the host administrator overrides the Xen command line with `gnttab=max-ver:2`.

- **Decisive observation for a lab test:**
  On an `r44` host booted with `gnttab=max-ver:2`, a 2-vCPU PVH qube switching its grant table to v2, mapping its status frame into its P2M, forcing M2P invalidation / racing `XENMEM_add_to_physmap` (`XENMAPSPACE_gmfn`) on vCPU 0 against `GNTTABOP_set_version` (`version = 1`) on vCPU 1 retains a valid `p2m_ram_rw` EPT/NPT mapping to the freed Xen-heap MFN after `gnttab_unpopulate_status_frames()` calls `free_xenheap_page()`.

- **Duplicate search:**
  - **Upstream newest tree (`work/xen.git` `staging` `4d908c5ec8` / `stable-4.22` `59e7e39179`):** Fixed after `RELEASE-4.22.0` by `XSA-540` (`CVE-2026-142560`, `staging` commit `d2cb35d1b1cc`, `stable-4.22` commit `4616436e5e`), which stops freeing v2 status frames during `v2 -> v1` transitions for the lifetime of the domain and simplifies `gnttab_map_frame_end(d)` in `xenmem_add_to_physmap_one()`. Absent from `QubesOS/qubes-vmm-xen` `main` (`9b0525df4bcc`) and `QubesOS/xen` `dev-qubes` (`5e529e4e7b`).
  - **`xsa-history.tsv`:** Listed as `XSA-540:d2cb35d1b1cc(+6)` (completing `XSA-486:02708d3b51b0(+5)`).
  - **Tracker (`/srv/qubes-lab/tracker`):** Documented in `proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md:5,12,57-59` (`EXP-U60-03`).

- **Comparison with `r43`:**
  **Present in `r43` as well** (mitigated by the same Qubes patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` in `qubes-vmm-xen` `release4.3`).

- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/mm/p2m.c:xenmem_add_to_physmap_one` and `query "map or unmap grant table status frame in guest physmap under grant_write_lock"`:
    - `xen/common/grant_table.c:gnttab_map_frame_begin` (`4317-4355`, query rank 3) and `gnttab_map_frame_end` (`4357-4362`, query rank 1): hold `grant_write_lock` and a page ref only for `XENMAPSPACE_grant_table`, not subsequent `XENMAPSPACE_gmfn` or `p2m_add_page` operations.
    - `xen/arch/x86/mm/p2m.c:p2m_add_page` (`703,751`, similar rank 2): sets `INVALID_M2P_ENTRY` before alias removal and fails to restore M2P on error (part of the same `XSA-540` advisory root cause, eliminated once v2 status frames are kept for domain lifetime).

- **Optional features / parameters and Qubes defaults:**
  - `gnttab=max-ver:<1|2>` (`opt_gnttab_max_version` in `xen/common/grant_table.c`): defaults to `1` in Qubes OS via `qubes-vmm-xen` patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` on both `release4.3` and `main`. Only dom0/bootloader Xen command-line configuration can raise it to `2`; guests and stub domains cannot change it.

- **Ratings:**
  - `defect: high` — Race and M2P/P2M desynchronization allow a freed Xen-heap page (`gt->status[i]`) to remain mapped read-write in a guest's P2M (`CVE-2026-142560` / `XSA-540`).
  - `trigger under Qubes defaults: low` — Grant table v2 is disabled by default in Qubes OS (`opt_gnttab_max_version = 1`, patch `1015`), so reaching the vulnerable v2 status-frame code requires a non-default `gnttab=max-ver:2` hypervisor boot parameter.

---

## LEAD X44-0125-05 | xen/arch/x86/mm/p2m.c:2163 | relinquish_p2m_mapping() unmaps p2m_map_foreign entries without extra page ref, tripping p2m_entry_modify() ASSERT_UNREACHABLE / -EILSEQ

- **Path from attacker to line:**
  - Prior to teardown, a translated domain `d` with `XSM_DM_PRIV` or `XSM_TARGET` over another domain `fdom` installs at least one `p2m_map_foreign` entry in `d`'s host P2M via `do_memory_op()` `XENMEM_acquire_resource` (`xen/common/memory.c:1828` -> `acquire_resource()` `memory.c:1509` -> `set_foreign_p2m_entry()`) or `XENMEM_add_to_physmap_batch` (`XENMAPSPACE_gmfn_foreign` -> `p2m_add_foreign()` `p2m.c:1968` -> `set_foreign_p2m_entry()`).
  - Domain teardown: `do_domctl()` `XEN_DOMCTL_destroydomain` (`xen/common/domctl.c:575`) -> `domain_kill(d)` (`xen/common/domain.c:1333`) -> `domain_relinquish_resources(d)` (`xen/arch/x86/domain.c:2522`) -> `relinquish_p2m_mapping(d)` (`xen/arch/x86/mm/p2m.c:2132-2190`) -> `p2m_set_entry(p2m, _gfn(gfn), INVALID_MFN, order, p2m_invalid, p2m->default_access)` (`p2m.c:2163-2164`) -> `ept_set_entry()` -> `atomic_write_ept_entry()` (`xen/arch/x86/mm/p2m-ept.c:45`) [or `p2m_pt_set_entry()` -> `write_p2m_entry()` (`xen/arch/x86/mm/p2m-pt.c:132`)] -> `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1090-1110`).

- **What the attacker controls and what goes wrong:**
  The translated domain `d` leaves one or more `p2m_map_foreign` entries mapped in its P2M when `d` shuts down, crashes, or is destroyed (instead of explicitly calling `XENMEM_remove_from_physmap` before exiting). In `relinquish_p2m_mapping()` (`p2m.c:2155-2173`):
  ```c
  /* xen/arch/x86/mm/p2m.c:2155-2173 */
          _get_gfn_type_access(p2m, _gfn(gfn), &t, &a, 0, &order, 0);
          ASSERT(IS_ALIGNED(gfn, 1UL << order));

          if ( t == p2m_map_foreign )
          {
              ASSERT(p2m->nr_foreign);
              ASSERT(order == 0);

              rc = p2m_set_entry(p2m, _gfn(gfn), INVALID_MFN, order, p2m_invalid,
                                 p2m->default_access);
              if ( rc )
              {
                  printk(XENLOG_ERR
                         "%pd: failed to unmap foreign page %" PRI_gfn " order %u error %d\n",
                         d, gfn, order, rc);
                  ASSERT_UNREACHABLE();
                  break;
              }
          }
  ```
  Unlike `XENMEM_remove_from_physmap` (`xen/common/memory.c:1795-1800`, which calls `page = get_page_from_gfn(d, xrfp.gpfn, NULL, P2M_ALLOC)` before `guest_physmap_remove_page()` and `put_page(page)` after), `relinquish_p2m_mapping()` calls `_get_gfn_type_access()` — taking **no** extra reference on the foreign page `pg` — and immediately calls `p2m_set_entry(..., p2m_invalid)`. Inside `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1090-1109`, added in commit `ac607edc2e`):
  ```c
  /* xen/arch/x86/include/asm/p2m.h:1090-1109 */
      case p2m_map_foreign:
      {
          struct page_info *pg = mfn_valid(ofn) ? mfn_to_page(ofn) : NULL;
          unsigned long ci = pg ? ACCESS_ONCE(pg->count_info) : 0;

          if ( !pg || p2m != p2m_get_hostp2m(p2m->domain) ||
               /*
                * Rely on the caller also holding a reference to the page, so
                * that the put_page() below doesn't cause the page to be
                * freed, as it still has to be removed from the p2m.
                */
               (ci & PGC_count_mask) <= (ci & PGC_allocated ? 2 : 1) ||
               !p2m->nr_foreign )
          {
              ASSERT_UNREACHABLE();
              return -EILSEQ;
          }
          put_page(pg);
          p2m->nr_foreign--;
          break;
      }
  ```
  For any normal foreign-mapped RAM page (which holds `1` allocation reference with `PGC_allocated` plus `1` reference from `p2m_map_foreign`, so `ci == (PGC_allocated | 2)` and `(ci & PGC_count_mask) == 2 <= 2`) or any foreign page whose owner already freed it / destroyed the IOREQ server (so `PGC_allocated` is clear and `ci == 1` [or `PGC_extra | 1`], `(ci & PGC_count_mask) == 1 <= 1`), the check `(ci & PGC_count_mask) <= (ci & PGC_allocated ? 2 : 1)` evaluates to **true**:
  - **Immediate hypervisor panic on debug builds (`shown`):** `p2m_entry_modify()` hits `ASSERT_UNREACHABLE()` at `asm/p2m.h:1104` (and `relinquish_p2m_mapping()` hits `ASSERT_UNREACHABLE()` at `p2m.c:2170`), crashing the host when `CONFIG_DEBUG=y`.
  - **Permanent `-EILSEQ` domain-destruction failure, zombie domain leak, and pinned foreign page references on release builds (`shown`):** On release builds (`CONFIG_DEBUG=n`, Qubes default), `p2m_entry_modify()` returns `-EILSEQ` (`-84`) without clearing the P2M entry, without calling `put_page(pg)`, and without decrementing `p2m->nr_foreign`. `relinquish_p2m_mapping()` logs `"%pd: failed to unmap foreign page ... error -84"`, saves `p2m->teardown_gfn = gfn`, and returns `-EILSEQ` to `domain_relinquish_resources()` (`xen/arch/x86/domain.c:2522`) -> `domain_kill()` (`xen/common/domain.c:1333-1342`), which aborts `XEN_DOMCTL_destroydomain` with `-EILSEQ`. Every subsequent `XEN_DOMCTL_destroydomain` retry resumes at `p2m->teardown_gfn == gfn` and fails with `-EILSEQ`, permanently leaking the dying domain `d`, its unfreed memory, and its page references on `fdom` (preventing `fdom` from completing teardown either if `fdom` owns those pages).

- **Preconditions under Qubes defaults:**
  - Creating a `p2m_map_foreign` entry requires a translated domain `d` (`paging_mode_translate(d) == true`, i.e., PVH or HVM) that passes either `xsm_map_gmfn_foreign(XSM_TARGET, d, fdom)` with `d != fdom` (`XENMAPSPACE_gmfn_foreign`) or `xsm_acquire_resource(XSM_DM_PRIV, fdom)` (`XENMEM_acquire_resource`, e.g., IOREQ server frames or grant table frames of `fdom`), followed by `d` being destroyed (for example via `SCHEDOP_shutdown` / `domain_crash` causing `xl` / `libvirt` in dom0 to issue `XEN_DOMCTL_destroydomain`).
  - Under Qubes OS defaults, stub domains are PV64 (`LIBXL_DOMAIN_TYPE_PV` in `tools/libs/light/libxl_dm.c:2070,2082`) and dom0 is PV64 (`!paging_mode_translate`), while HVM/PVH qubes have `d->target == NULL` and are rejected by `rcu_lock_remote_domain_by_id()` (`xen/common/memory.c:1433`, `p2m.c:1919`) on `DOMID_SELF` / own domid and by `xsm_domain_resource_map(XSM_DM_PRIV)` / `xsm_map_gmfn_foreign(XSM_TARGET)` on any remote domid. Reaching `t == p2m_map_foreign` in `relinquish_p2m_mapping()` therefore requires a PVH/HVM stub domain (or custom XSM policy granting a translated domain foreign-map privilege). Nothing required for reachability remained unestablished.

- **Decisive observation for a lab test:**
  When a translated domain holding any `p2m_map_foreign` entry (whose target page has no extra unrelated page reference) is destroyed via `xl destroy` / `XEN_DOMCTL_destroydomain`, Xen prints `d<id>: failed to unmap foreign page <gfn> order 0 error -84` on a release build and `xl destroy` fails with `EILSEQ` (`84`), leaving `d<id>` permanently in dying/zombie state in `xl list` (or triggers `ASSERT_UNREACHABLE()` at `xen/arch/x86/include/asm/p2m.h:1104` on a debug hypervisor).

- **Duplicate search:**
  - **Upstream newest tree (`work/xen.git` `staging` `4d908c5ec8` / `stable-4.22` `59e7e39179`):** **NOT FIXED UPSTREAM.** Verified `staging:xen/arch/x86/mm/p2m.c:2211-2226` and `staging:xen/arch/x86/include/asm/p2m.h:1090-1110` at `4d908c5ec8`: `relinquish_p2m_mapping()` (added in `845a60b63be1`) and `p2m_entry_modify()` (tightened in `ac607edc2e26`) are completely unchanged and still contain this bug.
  - **`xsa-history.tsv`:** None.
  - **Tracker (`/srv/qubes-lab/tracker`):** Zero existing findings or advisories cover this defect (`XF44-0098/FINDINGS.md:114` and `XF44-0092/FINDINGS.md:126` previously assumed `relinquish_p2m_mapping()` worked cleanly without checking `p2m_entry_modify()`'s `(ci & PGC_count_mask) <= (ci & PGC_allocated ? 2 : 1)` guard from `ac607edc2e26`).

- **Comparison with `r43`:**
  **Not present in this `-EILSEQ`/`ASSERT_UNREACHABLE()` form in `r43`.** `r43` (`Xen 4.19.6-9`) has `relinquish_p2m_mapping()`, but does **not** have commit `ac607edc2e26` in `xen/arch/x86/include/asm/p2m.h`, so `r43`'s `p2m_entry_modify()` unconditionally calls `put_page(mfn_to_page(ofn))` without the reference-count guard (Note: in `relinquish_p2m_mapping()`, `d->is_dying` is already set, all vCPUs of `d` are paused, and `pci_release_devices(d)` + `iommu_free_pgtables(d)` have already run at `xen/arch/x86/domain.c:2483,2489`).

- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/mm/p2m.c:relinquish_p2m_mapping` and `query "unmap or clear p2m_map_foreign entry with p2m_set_entry and drop page reference"`:
    - `xen/common/memory.c:do_memory_op` `XENMEM_remove_from_physmap` (`1795-1801`): clean; explicitly calls `page = get_page_from_gfn(d, xrfp.gpfn, NULL, P2M_ALLOC)` before `guest_physmap_remove_page()` and `put_page(page)` after `p2m_unlock`, satisfying `p2m_entry_modify()`.
    - `xen/arch/x86/mm/p2m.c:xenmem_add_to_physmap_one` (`2080`, similar rank 9) and `p2m_add_foreign` (`1956`, similar rank 11, query rank 4): also call `p2m_remove_page()` without an extra page reference when `is_special_page()` is true (`LEAD X44-0125-03`, fixed upstream in `4565af21821a` by forbidding `p2m_is_special()` overwrites).
    - `xen/arch/x86/mm/p2m-basic.c:p2m_teardown` (`148-194`, similar rank 3): frees P2M page-table pages after `relinquish_p2m_mapping()` has already dropped `p2m_map_foreign` references; does not call `p2m_entry_modify()`.
    - `xen/arch/x86/mm/p2m.c:clear_mmio_p2m_entry` (`1203-1243`, similar rank 10, query rank 6) and `p2m_remove_identity_entry` (`1286-1322`, query rank 9): clean; both check `t == p2m_mmio_direct` before calling `p2m_set_entry(..., p2m_invalid)`.

- **Optional features / parameters and Qubes defaults:**
  - Stub-domain virtualization mode (`dm_config->c_info.type`): hardcoded to `LIBXL_DOMAIN_TYPE_PV` in `tools/libs/light/libxl_dm.c:2070,2082`; guests and stub domains cannot change their domain type.
  - Hypervisor debug assertions (`CONFIG_DEBUG`): unset (`# CONFIG_DEBUG is not set`) in Qubes `xen/.config` (`r44` and `r43`), selecting the release-build `-EILSEQ` permanent teardown failure rather than the debug-build `ASSERT_UNREACHABLE()` host panic; guests cannot change it.
  - XSM policy (`CONFIG_XSM_FLASK`): disabled in Qubes `xen/.config` (dummy XSM in `xen/include/xsm/dummy.h`); guests cannot change it.

- **Ratings:**
  - `defect: high` — Unfixed upstream bug in `relinquish_p2m_mapping()` (`845a60b63be1` + `ac607edc2e26`): unmapping any `p2m_map_foreign` entry without an extra caller reference deterministically trips `p2m_entry_modify()`'s reference-count check, panicking debug hypervisors (`ASSERT_UNREACHABLE()`) and permanently failing `XEN_DOMCTL_destroydomain` with `-EILSEQ` on release hypervisors.
  - `trigger under Qubes defaults: low` — Creating a `p2m_map_foreign` entry on x86 requires a translated (`PVH`/`HVM`) domain with `XSM_DM_PRIV` or `XSM_TARGET` over another domain, whereas Qubes OS defaults run stub domains and dom0 as PV64.
