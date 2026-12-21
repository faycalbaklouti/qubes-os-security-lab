# Findings — X43-0038 (`xen/arch/x86/mm.c:1-1408`, tree `r43`)

## LEAD X43-0038-01 | xen/arch/x86/mm.c:1031 | `get_page_from_l1e()` sets `_PGT_non_coherent` without a type ref on foreign WC mappings of external-paging pages, racing with non-atomic `type_info` RMW in `_get_page_type()`

- **Path from the attacker to the line:**
  - Entry 1: `HYPERVISOR_mmu_update` -> `do_mmu_update()` (`xen/arch/x86/mm.c:3989`) -> `mod_l1_entry()` (`xen/arch/x86/mm.c:4145`, definition `:2156`) -> `get_page_from_l1e(nl1e, pt_dom, pg_dom)` (`xen/arch/x86/mm.c:2226`, definition `:852`) -> `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` (`xen/arch/x86/mm.c:1031`).
  - Entry 2: `HYPERVISOR_update_va_mapping_otherdomain` -> `do_update_va_mapping_otherdomain()` (`xen/arch/x86/mm.c:4586`) -> `__do_update_va_mapping()` (`xen/arch/x86/mm.c:4595`, definition `:4473`) -> `mod_l1_entry()` (`xen/arch/x86/mm.c:4511`) -> `get_page_from_l1e()` (`xen/arch/x86/mm.c:2226` -> `:1031`).
  - Concurrent racing path on the target HVM page (starting from initial `type_info == 0`): any path invoking `get_page_type(page, PGT_writable_page)` (e.g. `GNTTABOP_map_grant_ref` with `GNTMAP_device_map` at `xen/common/grant_table.c:1195`, `GNTTABOP_copy` at `xen/common/grant_table.c:3044`, `event_fifo.c:431`, `ioreq.c:284`, `memory.c:1980`, `domain.c:1576`) -> `_get_page_type()` (`xen/arch/x86/mm.c:2896`) -> non-atomic `page->u.inuse.type_info |= PGT_validated;` (`xen/arch/x86/mm.c:3123`).

- **What the attacker controls and what goes wrong:**
  A compromised PV64 device-model stub domain (`l1e_owner`) for an HVM driver domain (`pg_owner`, e.g. `sys-net` or `sys-usb`) has non-empty `iomem_caps`/`ioport_caps`, so `l1_disallow_mask(l1e_owner)` (`xen/arch/x86/mm.c:176-182`) permits `PAGE_CACHE_ATTRS`. The stub domain supplies a foreign `foreigndom = target_hvm_domid` (`xsm_mmu_update` succeeds because `stubdom->target == target_hvm`) and an L1 PTE containing a RAM MFN owned by `target_hvm` with flags `_PAGE_PRESENT | _PAGE_RW | _PAGE_WC`.

  In `get_page_from_l1e()` (`xen/arch/x86/mm.c:1006-1031`):
  ```c
    write = (l1f & _PAGE_RW) &&
            ((l1e_owner == pg_owner) || !paging_mode_external(pg_owner));
    if ( write && !get_page_type(page, PGT_writable_page) )
    {
        gdprintk(XENLOG_WARNING, "Could not get page type PGT_writable_page\n");
        goto could_not_pin;
    }
    ...
    if ( !boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP) &&
         (l1f & (PAGE_CACHE_ATTRS | _PAGE_RW)) == (_PAGE_WC | _PAGE_RW) )
        set_bit(_PGT_non_coherent, &page->u.inuse.type_info);
  ```
  Because `l1e_owner != pg_owner` and `paging_mode_external(pg_owner)` is true for the HVM target, `write` is `false` and `get_page_from_l1e()` skips `get_page_type(page, PGT_writable_page)`. On CPUs without `X86_FEATURE_XEN_SELFSNOOP` (all AMD CPUs), line 1031 still mutates `page->u.inuse.type_info` via `set_bit(_PGT_non_coherent, ...)` without holding a type reference.

  Concurrently, `_get_page_type()` (`xen/arch/x86/mm.c:3116-3124`) assumes exclusive access to `page->u.inuse.type_info` while the page is validate-locked (`PGT_writable_page | 1`, `PGT_validated == 0`) and performs a non-atomic read-modify-write:
  ```c
    /*
     * per validate_page(), non-atomic updates are fine here.
     */
    if ( type == PGT_writable_page || type == PGT_shared_page )
        page->u.inuse.type_info |= PGT_validated;
  ```
  If CPU A reads `page->u.inuse.type_info` (`PGT_writable_page | 1`, `_PGT_non_coherent == 0`) at line 3123, CPU B executes `set_bit(_PGT_non_coherent, ...)` at line 1031, and CPU A writes back `PGT_writable_page | PGT_validated | 1`, the `_PGT_non_coherent` bit is silently lost.

  Consequences:
  - **shown:** `PGT_non_coherent` is cleared despite an active writable `_PAGE_WC` mapping on a non-Self-Snoop CPU; when the page is later freed, `cleanup_page_mappings()` (`xen/arch/x86/mm.c:2509`) tests `__test_and_clear_bit(_PGT_non_coherent, &page->u.inuse.type_info)`, reads 0, and skips `cache_flush(addr, PAGE_SIZE)`.
  - **inferred:** The freed page can return to Xen's heap with non-coherent WC/WB cache aliases un-flushed, weakening the XSA-402 / CVE-2022-26364 cache-coherency guarantee when the frame is later allocated to Xen or another domain (such as a PV domain promoting it to a page table).

- **Preconditions under Qubes defaults (and unknowns):**
  - Attacker controls a PV64 stub domain (`*-dm`) whose target is an HVM domain with at least one passed-through PCI device (e.g. `sys-net-dm`, `sys-usb-dm`), so `iomem_caps` or `ioport_caps` is non-empty and `l1_disallow_mask()` allows `_PAGE_WC`.
  - Host CPU does not advertise `X86_FEATURE_XEN_SELFSNOOP` (set only in `xen/arch/x86/cpu/intel.c:107`; false on AMD CPUs).
  - A concurrent `get_page_type(page, PGT_writable_page)` executes on a newly allocated HVM target page (`type_info == 0`) on another pCPU inside the single-instruction read-modify-write window of line 3123.
  - XSM is off (`# CONFIG_XSM is not set`); dummy XSM allows `stubdom` -> `target_hvm` via `XSM_TARGET`.
  - Unknown: exact win rate of the race window on bare-metal AMD hardware without hypervisor instrumentation, and whether a stubdom can reliably induce a host-memory corruption or information leak from the skipped `cache_flush()` alone after reallocation.

- **Decisive observation for a lab test:**
  On an AMD host (`!X86_FEATURE_XEN_SELFSNOOP`), observe `page->u.inuse.type_info` (via instrumentation or Xen trace) when one pCPU executes `get_page_from_l1e()` (`mm.c:1031`) for a foreign `_PAGE_WC | _PAGE_RW` mapping of an HVM page (`type_info == 0`) while a second pCPU executes `_get_page_type(page, PGT_writable_page)` (`mm.c:3123`) on the same page. A lost update is confirmed when `get_page_from_l1e()` returns `0` after taking the `_PGT_non_coherent` branch, yet `page->u.inuse.type_info & PGT_non_coherent` is `0` once both calls return, and `cleanup_page_mappings()` (`mm.c:2509`) subsequently does not invoke `cache_flush()` when the page is freed.

- **Duplicate search:**
  - `git log -L :get_page_from_l1e:xen/arch/x86/mm.c` and inspection of `HEAD` in `ssh aws /srv/qubes-lab/repos/xen` (`dev-qubes`, 4.23-unstable): **unfixed upstream** — `HEAD:xen/arch/x86/mm.c:1070` still calls `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` with `write == false`, and `HEAD:xen/arch/x86/mm.c:3136` still performs non-atomic `page->u.inuse.type_info |= PGT_validated;`.
  - `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`. Upstream git history shows `c1c9cae3a9` (XSA-402 / CVE-2022-26364) introduced `mm.c:1029-1031`; no subsequent fix addressed this race.
  - Tracker grep (`/srv/qubes-lab/tracker` on `aws`): **duplicate of `X44-0111-01`** in `/srv/qubes-lab/tracker/work/XF44-0111/FINDINGS.md` (the `r44` counterpart chunk for `xen/arch/x86/mm.c:1-1404`), which identified the same race on `r44` (`mm.c:1027` vs `:3122`) and noted it is also present in `r43`. Not yet submitted upstream.

- **Comparison with `r44`:**
  `r44` has the exact same defect at `xen/arch/x86/mm.c:1027` (`set_bit(_PGT_non_coherent, &page->u.inuse.type_info)`) and `xen/arch/x86/mm.c:3122` (`page->u.inuse.type_info |= PGT_validated;`), with `l1_disallow_mask(d)` using the equivalent `!cache_flush_permitted(d)` helper.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:get_page_from_l1e -k 15`: checked top hits `put_page_from_l1e` (`mm.c:1194`), `get_page_from_l{2,3,4}e` (`mm.c:1122,1146,1170`), `put_page_from_l{2,3,4}e` (`mm.c:1287,1300,1313`), `mod_l1_entry` (`mm.c:2156`), `promote_l1_table` (`mm.c:1321`), `get_page_and_type_from_mfn` (`mm.c:1059`). None set `_PGT_non_coherent` (`get_page_from_l1e` is the sole setter in the tree; `pv/grant_table.c:108` asserts `cache_flags == 0` for RAM).
  - `xenidx.py query --tree r43 "modify page type_info bit without holding page type reference racing with non-atomic update" -k 15`: checked `_get_page_type` (`mm.c:2896-3148`), `_put_page_type` (`mm.c:2787-2893`), `_put_final_page_type` (`mm.c:2747-2784`), `validate_page` (`mm.c:2609-2680`), `cleanup_page_mappings` (`mm.c:2465-2518`). Confirmed:
    - `_get_page_type` line 3123 (`page->u.inuse.type_info |= PGT_validated;`) is the reachable non-atomic RMW for `PGT_writable_page` on HVM/PVH pages;
    - `_get_page_type` line 3113 (`page->u.inuse.type_info &= ~PGT_non_coherent;`) runs only when `type != PGT_writable_page` (not reached for HVM pages under `!CONFIG_MEM_SHARING`);
    - `validate_page` (`mm.c:2653,2658,2669`) and `_put_final_page_type` (`mm.c:2766,2773,2780`) run only on PV pagetable/segdesc pages (where `get_page_from_l1e` holds `PGT_writable_page` via `write == true`);
    - `cleanup_page_mappings` (`mm.c:2500`) runs only when `count_info` reaches 0 (no active L1E can hold a reference).

- **Optional features, modes, and parameters:**
  - **Linux PV64 stub domain for HVM qubes:** Qubes default ON (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `vm.features.check_with_template('linux-stubdom', True)`; `tools/libs/light/libxl_dm.c:2314` sets `LIBXL_DOMAIN_TYPE_PV`); guest cannot change it.
  - **PCI BAR `iomem_caps`/`ioport_caps` granted to PCI-passthrough stub domains:** Qubes default ON for HVM qubes with PCI devices (`sys-net`, `sys-usb`) via `0607-libxl-add-pcidevs-to-stubdomain-earlier.patch` (`tools/libs/light/libxl_dm.c:2494` -> `libxl_pci.c:1459,1469`); guest cannot change it.
  - **Non-Self-Snoop CPU (`!X86_FEATURE_XEN_SELFSNOOP`):** Hardware-dependent — TRUE on AMD CPUs, FALSE on Intel CPUs (`xen/arch/x86/cpu/intel.c:107`); guest cannot change it.
  - **XSM:** Qubes default OFF (`# CONFIG_XSM is not set` in `trees/r43/xen/.config`); guest cannot change it.

- **Ratings:**
  - `defect: high` — Unsynchronized `set_bit` against a non-atomic RMW on `page->u.inuse.type_info` directly violates `_get_page_type()`'s exclusive-access invariant and can silently drop the XSA-402 `_PGT_non_coherent` flag.
  - `trigger under Qubes defaults: medium` — Reachable from default PCI-passthrough PV64 stub domains (`sys-net-dm`/`sys-usb-dm`) on AMD Qubes hosts, but requires winning a narrow race window during an HVM page's initial `0 -> PGT_writable_page` transition and does not apply on Intel hosts (which set `X86_FEATURE_XEN_SELFSNOOP`).

---

## LEAD X43-0038-02 | xen/arch/x86/mm.c:1241 | `put_page_from_l1e()` drops `PGT_writable_page` on foreign writable PV mappings without flushing `l1e_owner`'s TLB

- **Path from the attacker to the line:**
  Setup: PV64 domain A (`pg_owner`, e.g. a compromised PV64 stub domain) creates a writable grant for its RAM page `P` to PV64 domain B (`l1e_owner`, e.g. a second compromised PV64 stub domain), and B maps it via `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref)` -> `do_grant_table_op()` (`xen/common/grant_table.c:3698`) -> `gnttab_map_grant_ref()` (`:3725`, def `:1384`) -> `map_grant_ref()` (`:1398`, def `:1002`) -> `get_page_type(pg, PGT_writable_page)` (`:1217`, since `gnttab_host_mapping_get_page_type` at `xen/arch/x86/include/asm/grant_table.h:66-67` is true when `!paging_mode_external(rd)`) -> `create_grant_host_mapping()` (`:1222`) -> `create_grant_pv_mapping()` (`xen/arch/x86/pv/grant_table.c:36`). B touches the mapping to populate its hardware TLB.

  Trigger paths (all reach `put_page_from_l1e()` at `xen/arch/x86/mm.c:1194` -> `put_page_and_type(page)` at `:1241` with NO TLB flush of `l1e_owner`):
  - Entry 1 (`mod_l1_entry`): `HYPERVISOR_mmu_update` -> `do_mmu_update()` (`xen/arch/x86/mm.c:3989`) -> `mod_l1_entry()` (`mm.c:4145`, def `:2156`) -> `put_page_from_l1e(ol1e, pt_dom)` (`mm.c:2258` -> `:1241`). `do_mmu_update()` does not set `flush_linear_pt` or flush TLB for L1 updates (`mm.c:4144-4147,4319`).
  - Entry 2 (`do_update_va_mapping` with `flags == 0` / `UVMF_NONE`): `HYPERVISOR_update_va_mapping` -> `do_update_va_mapping()` (`mm.c:4574`) -> `__do_update_va_mapping()` (`mm.c:4473`) -> `mod_l1_entry()` (`mm.c:4511`) -> `put_page_from_l1e()` (`mm.c:2258` -> `:1241`).
  - Entry 3 (`demote_l1_table`): `HYPERVISOR_mmuext_op(MMUEXT_UNPIN_TABLE)` or L2 unmap -> `_put_final_page_type()` (`mm.c:2750`) -> `devalidate_page()` (`mm.c:2717`) -> `demote_l1_table()` (`mm.c:1851`) -> `put_page_from_l1e(pl1e[i], d)` (`mm.c:1860` -> `:1241`).
  - Entry 4 (`create_grant_pv_mapping` overwrite): `GNTTABOP_map_grant_ref` targeting the same L1 slot -> `create_grant_pv_mapping()` (`xen/arch/x86/pv/grant_table.c:100,121`) -> `put_page_from_l1e(ol1e, currd)` (`mm.c:1241`).
  - Entry 5 (`replace_grant_pv_mapping` error path): `GNTTABOP_unmap_and_replace` with `new_addr` pointing to the foreign writable PTE and a failing `host_addr` -> `steal_linear_address()` (`pv/grant_table.c:253`) -> error path `put_page_from_l1e(nl1e, currd)` (`pv/grant_table.c:319` -> `mm.c:1241`).
  - Entry 6 (`ptwr_emulated_update`): write fault on RO L1 table -> `ptwr_emulated_update()` (`xen/arch/x86/pv/ro-page-fault.c:69`) -> `put_page_from_l1e(ol1e, d)` (`:211` -> `mm.c:1241`).

- **What the attacker controls and what goes wrong:**
  In `put_page_from_l1e()` (`xen/arch/x86/mm.c:1194-1244`):
  ```c
  void put_page_from_l1e(l1_pgentry_t l1e, struct domain *l1e_owner)
  {
      unsigned long     pfn = l1e_get_pfn(l1e);
      struct page_info *page;
      struct domain    *pg_owner;

      if ( !(l1e_get_flags(l1e) & _PAGE_PRESENT) || is_iomem_page(_mfn(pfn)) )
          return;

      page = mfn_to_page(_mfn(pfn));
      pg_owner = page_get_owner(page);
      ...
  #if _PAGE_GNTTAB
      if ( (l1e_get_flags(l1e) & _PAGE_GNTTAB) &&
           !l1e_owner->is_shutting_down && !l1e_owner->is_dying )
      {
          ...
          pv_inject_hw_exception(X86_EXC_GP, 0);
      }
  #endif

      if ( (l1e_get_flags(l1e) & _PAGE_RW) &&
           ((l1e_owner == pg_owner) || !paging_mode_external(pg_owner)) )
          put_page_and_type(page);
      else
          put_page(page);
  }
  ```
  In Qubes release builds (`# CONFIG_DEBUG is not set`, so `NDEBUG` is defined), `_PAGE_GNTTAB` is `0` (`xen/arch/x86/include/asm/page.h:347-352`), so the `#if _PAGE_GNTTAB` block is compiled out (and even in debug builds it only injects `#GP` and still falls through to line 1241).

  Unlike explicit `GNTTABOP_unmap_grant_ref` — which calls `gnttab_flush_tlb(current->domain)` (`xen/common/grant_table.c:1721,1736`) between clearing the PTE and calling `put_page_type(pg)` in `unmap_common_complete()` (`:1658`) — `put_page_from_l1e()` drops `PGT_writable_page` via `put_page_and_type(page)` immediately without flushing `l1e_owner->dirty_cpumask`.

  When `pg_owner` (a PV domain distinct from `l1e_owner`, so `!paging_mode_external(pg_owner)` is true) subsequently promotes `page` from `PGT_writable_page` (count 0) to `PGT_l1_page_table` (or `PGT_seg_desc_page`), `_get_page_type()` (`xen/arch/x86/mm.c:3038-3070`) flushes ONLY `pg_owner->dirty_cpumask`:
  ```c
            cpumask_copy(mask, d->dirty_cpumask);

            /* Don't flush if the timestamp is old enough */
            tlbflush_filter(mask, page->tlbflush_timestamp);

            if ( unlikely(!cpumask_empty(mask)) )
                flush_mask(mask, ...);
  ```
  Here `d` is `page_get_owner(page)` (`pg_owner`), not `l1e_owner`. Any pCPU running `l1e_owner` that is not in `pg_owner->dirty_cpumask` (and even a single-vCPU `l1e_owner` on the same pCPU when XPTI is disabled on AMD / Meltdown-immune Intel CPUs, or when PCID `X86_CR3_NOFLUSH` is active) retains a live writable hardware TLB entry for `page` after `page` has completed `promote_l1_table()` / `validate_segdesc_page()`.

  Consequences:
  - **shown:** `put_page_from_l1e()` releases the final `PGT_writable_page` reference on a foreign PV-owned page without flushing `l1e_owner`'s TLB, and `_get_page_type()` (`mm.c:3051`) flushes only `pg_owner->dirty_cpumask`. `page` can therefore become a validated `PGT_l1_page_table` (or `PGT_seg_desc_page`) of `pg_owner` while `l1e_owner` still holds an active writable TLB translation to `page`.
  - **inferred:** Writes through the stale writable TLB entry bypass Xen's PV pagetable/descriptor validation (`get_page_from_l1e`, `promote_l1_table`), allowing two cooperating compromised PV64 stub domains to place arbitrary raw L1 PTEs into a live hardware page table and obtain arbitrary host physical memory read/write.

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires two distinct PV64 domains (`l1e_owner != pg_owner`) where `pg_owner` retypes the granted page while the active grant's `GTF_writing` flag remains set (i.e. cooperating domains: two compromised PV64 stub domains, such as two HVM qubes' `*-dm` stub domains).
  - XSM is off (`# CONFIG_XSM is not set`), so `xsm_grant_mapref` (`xen/include/xsm/dummy.h:192-197`) uses `XSM_HOOK` and permits grants between any two domains once the grantor's domid (allocated sequentially from 1 by Qubes patch `1011`) and grant ref are known.
  - The mapper's pCPU does not undergo an unrelated full TLB flush (or context switch) between `put_page_from_l1e()` and the post-retype write; on AMD and Meltdown-immune Intel hosts XPTI is off so hypercall return does not flush CR3, and with XPTI+PCID `X86_CR3_NOFLUSH` preserves the guest PCID's TLB entries.
  - Note: for an HVM or PVH `pg_owner`, `gnttab_host_mapping_get_page_type()` and `put_page_from_l1e()` do not acquire/drop `PGT_writable_page`, and HVM/PVH domains do not create Xen-validated PV pagetables; for a non-cooperating PV64 `dom0`, Linux will not normally retype a page while its grant remains active (`GTF_writing` still set).

- **Decisive observation for a lab test:**
  With two PV64 domains A (`pg_owner`) and B (`l1e_owner`) on distinct pCPUs (or with B avoiding TLB flush across `do_mmu_update`), have A grant a writable page `P` to B, B map `P` via `GNTTABOP_map_grant_ref` and read/write the mapped virtual address to load its TLB, then B overwrite the L1 PTE via `HYPERVISOR_mmu_update` (`mod_l1_entry` -> `put_page_from_l1e`) without invoking `GNTTABOP_unmap_grant_ref` or flushing TLB. Verify that `P->u.inuse.type_info` drops to count 0, A then successfully pins `P` as `PGT_l1_page_table` (`MMUEXT_PIN_L1_TABLE` returns 0, `type_info == PGT_l1_page_table | PGT_validated | PGT_pinned | 1`), and a subsequent store by B to the previously mapped virtual address does not fault and modifies the contents of `P` as observed via a read-only mapping in A.

- **Duplicate search:**
  - `git log -L :put_page_from_l1e:xen/arch/x86/mm.c` and inspection of `HEAD` in `ssh aws /srv/qubes-lab/repos/xen` (`dev-qubes`, 4.23-unstable): **unfixed upstream** — `HEAD:xen/arch/x86/mm.c:1236-1285` has the exact same `put_page_from_l1e()` (only `domain_shutting_down()` rename in the `#if _PAGE_GNTTAB` block from `388ce1472d`) and still drops `PGT_writable_page` without flushing `l1e_owner`'s TLB.
  - `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`; no XSA commit in upstream git history fixes foreign writable TLB flushing in `put_page_from_l1e()`.
  - Tracker grep (`/srv/qubes-lab/tracker` on `aws`): **related / same root cause as `X44-0094-01`, `X44-0094-02`, `X44-0112-04`, and `V-012-10` (`XV-011` / `XV-012`)**, which reported the callers (`create_grant_pv_mapping`, `replace_grant_pv_mapping`, `mod_l1_entry`, `demote_l1_table`, `ptwr_emulated_update`) in `r44` and explicitly noted in `XV-011/VERIFY.md:50` that *"one fix in the owner of the reference drop (`put_page_from_l1e()` for foreign writable entries, or the type-change flush) covers all sites"* and that `r43` is equally affected. Not yet fixed upstream.

- **Comparison with `r44`:**
  `r44` has the identical code in `put_page_from_l1e()` (`xen/arch/x86/mm.c:1190-1240`, line 1237 `put_page_and_type(page)`), in `_get_page_type()` (`xen/arch/x86/mm.c:3050`, `cpumask_copy(mask, d->dirty_cpumask)`), and in all callers.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:put_page_from_l1e -k 15`: checked `put_page_from_l{2,3,4}e` (`mm.c:1287,1300,1313`), `promote_l1_table` (`mm.c:1321`), `mod_l1_entry` (`mm.c:2156`), `demote_l1_table` (`mm.c:1851`), `replace_grant_pv_mapping` (`pv/grant_table.c:188`).
    - `put_page_from_l{2,3,4}e` only release same-domain child pagetables (`l2`/`l3`/`l4` cannot reference foreign page tables), and `do_mmu_update` sets `flush_linear_pt = true` for L2–L4 updates (`mm.c:4155,4164,4173`).
    - `promote_l1_table` (`mm.c:1340,1366`) only calls `get_page_from_l1e(pl1e[i], d, d)` (same-domain `l1e_owner == pg_owner`) and rolls back before the L1 page is ever validated.
    - `mod_l1_entry`, `demote_l1_table`, `create_grant_pv_mapping`, `replace_grant_pv_mapping`, and `ptwr_emulated_update` are all callers of `put_page_from_l1e()` and all inherit this defect whenever `ol1e` / `nl1e` is a foreign writable PV PTE.
  - `xenidx.py query --tree r43 "drop writable page type reference on foreign L1 PTE unmap without flushing caller TLB" -k 15`: checked `demote_l{1,2,3,4}_table` (`mm.c:1851-2003`), `pv_destroy_ldt` (`pv/descriptor-tables.c:21-48` — same-domain `PGT_seg_desc_page`), `unmap_common_complete` (`common/grant_table.c:1605-1675` — safe because `gnttab_unmap_grant_ref` flushes `current->domain` TLB via `gnttab_flush_tlb()` at `:1721,:1736` before calling `unmap_common_complete()`), `cleanup_page_mappings` (`mm.c:2465-2518` — runs at general refcount 0), `hvm_unmap_guest_frame` (`hvm/hvm.c:2790-2822` — Xen-internal mapping).

- **Optional features, modes, and parameters:**
  - **PV64 Linux stub domains for HVM qubes:** Qubes default ON for every HVM qube (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `tools/libs/light/libxl_dm.c:2314`); default Qubes installations run multiple HVM qubes with PV64 stub domains (e.g. `sys-net-dm`, `sys-usb-dm`, plus any HVM qube); guest cannot change domain type.
  - **Grant tables (v1):** Qubes default ON (`CONFIG_GRANT_TABLE=y` in `trees/r43/xen/.config`; patch `1015` disables v2 by default, v1 suffices); guest cannot disable it, and any domain can create v1 grants up to `max_grant_frames`.
  - **XSM:** Qubes default OFF (`# CONFIG_XSM is not set` in `trees/r43/xen/.config`), so dummy XSM `xsm_grant_mapref` (`xen/include/xsm/dummy.h:192-197`) allows grants between any two domains; guest cannot change it.
  - **Debug build (`_PAGE_GNTTAB`):** Qubes default OFF (`# CONFIG_DEBUG is not set`, so `_PAGE_GNTTAB == 0`), though even with `_PAGE_GNTTAB != 0` `put_page_from_l1e()` still falls through to `put_page_and_type(page)` without flushing.

- **Ratings:**
  - `defect: high` — Dropping the final `PGT_writable_page` type reference on a foreign PV mapping without flushing the mapping domain's TLB breaks Xen's core PV page-table isolation invariant (allowing live writable TLB access to a validated hardware page table).
  - `trigger under Qubes defaults: medium` — Every prerequisite (multiple PV64 stub domains, grant tables v1, dummy XSM allowing inter-domain grants, sequential domids) holds under Qubes OS 4.3 defaults, but triggering host takeover requires two cooperating compromised PV64 stub domains (two distinct PV domains where the grantor retypes a page while its grant remains active).
