# Findings: X44-0124 (`xen/arch/x86/mm/p2m.c:1-1498`, r44)

## LEAD X44-0124-01 | xen/arch/x86/mm/p2m.c:416 | p2m_get_page_from_gfn slow path unlocks hostp2m instead of passed p2m

- **Consequences:**
  - (`shown`) When `p2m` is a `nestedp2m` rather than `hostp2m`, the slow path write-locks `p2m` (`get_gfn_type_access(p2m, ...)`) and increments `p2m->defer_flush`, then calls `put_gfn(p2m->domain, gfn_x(gfn))`, which unlocks `hostp2m` instead of `p2m`. This leaks `p2m->lock` write-locked and decrements `hostp2m->defer_flush` and `hostp2m->lock.recurse_count` without holding `hostp2m->lock`.
  - (`shown`) On debug builds (`CONFIG_DEBUG=y`), `p2m_put_gfn(hostp2m, ...)` fails `ASSERT(gfn_locked_by_me(p2m, gfn))` (`xen/arch/x86/mm/p2m.c:341`), crashing the host. On release builds (`CONFIG_DEBUG` unset in Qubes `xen/.config`), `--hostp2m->defer_flush` underflows `0 -> UINT_MAX` (preventing subsequent `p2m_unlock_and_tlb_flush` calls on `hostp2m`), `--hostp2m->lock.recurse_count` underflows `0 -> 0xffff`, and the permanently write-locked `nestedp2m->lock` deadlocks any other vCPU/PCPU acquiring that `nestedp2m` lock (`p2m_flush_nestedp2m`, `np2m_flush_base`, or `p2m_get_nestedp2m_locked`).

- **Path from attacker to line:**
  1. An HVM guest with nested HVM enabled enters L2 guest mode (`nestedhvm_is_n2(v)` true) and triggers an emulated guest virtual address walk (for example via `hvm_copy_from_guest_linear` / `hvm_translate_get_page` at `xen/arch/x86/hvm/hvm.c:3258`, `__hvm_copy` / `hvmemul_virtual_to_linear` at `xen/arch/x86/hvm/emulate.c:896,911`, or `hvm_fetch_from_guest_linear` at `xen/arch/x86/hvm/hvm.c:2826`).
  2. `paging_gva_to_gfn(v, va, &pfec)` (`xen/arch/x86/mm/p2m.c:1632-1657`) selects `p2m = p2m_get_nestedp2m(v)` (`p2m.c:1655`) and invokes `mode->gva_to_gfn(v, p2m, va, pfec)` (`p2m.c:1657`).
  3. `hap_gva_to_gfn_*_levels` (`xen/arch/x86/mm/hap/guest_walk.c:28-32`) calls `hap_p2m_ga_to_gfn_*_levels(v, p2m, cr3, gva, pfec, NULL)` (`xen/arch/x86/mm/hap/guest_walk.c:35-91`), which calls `p2m_get_page_from_gfn(p2m, top_gfn, &p2mt, NULL, P2M_ALLOC | P2M_UNSHARE)` (`hap/guest_walk.c:49`; also `hap/guest_walk.c:91` and `guest_walk_tables` -> `map_domain_gfn` at `xen/arch/x86/mm/guest_walk.c:548`).
  4. In `p2m_get_page_from_gfn` (`xen/arch/x86/mm/p2m.c:394-416`), if the fast path (`p2m_read_lock(p2m)`) observes `*t` satisfying `p2m_is_ram(*t)` (`p2m_ram_rw` in `nestedp2m`) while `get_page_from_mfn_and_type` returns `NULL` (for example when another vCPU concurrently drops or replaces the backing domain page), execution falls through line 408 to the slow path at lines 414-416.

- **Attacker-controlled inputs and defect (quoted from `r44`):**
  The guest controls L2 `CR3` / guest PTE GFNs (`gfn`) and concurrent P2M/physmap activity on its own domain. `xen/arch/x86/mm/p2m.c:394-418`:
  ```c
      if ( likely(!p2m_locked_by_me(p2m)) )
      {
          /* Fast path: look up and get out */
          p2m_read_lock(p2m);
          mfn = p2m_get_gfn_type_access(p2m, gfn, t, a, 0, NULL, 0);
          page = !(q & P2M_UNSHARE) || !p2m_is_shared(*t)
                 ? get_page_from_mfn_and_type(p2m->domain, mfn, *t)
                 : NULL;
          p2m_read_unlock(p2m);
  ...
          if ( !p2m_is_ram(*t) && !p2m_is_paging(*t) && !p2m_is_pod(*t) &&
               !mem_sharing_is_fork(p2m->domain) )
              return NULL;
      }

      /* Slow path: take the write lock and do fixups */
      mfn = get_gfn_type_access(p2m, gfn_x(gfn), t, a, q, NULL);
      page = get_page_from_mfn_and_type(p2m->domain, mfn, *t);
      put_gfn(p2m->domain, gfn_x(gfn));
  ```
  `put_gfn(p2m->domain, gfn_x(gfn))` (`xen/arch/x86/include/asm/p2m.h:517-524`) unconditionally calls `p2m_put_gfn(p2m_get_hostp2m(d), _gfn(gfn))` instead of `p2m_put_gfn(p2m, gfn)`.

- **Preconditions under Qubes defaults:**
  Requires an HVM domain with `nested_hvm` enabled (`nestedhvm_enabled(d)` true). `CONFIG_HVM=y` is enabled and `CONFIG_XSM` is disabled (`xen/.config`). Under Qubes defaults, `nested_hvm` is disabled for all qubes (`qubes-core-admin/templates/libvirt/xen.xml:25-27` disables `vmx` and `svm` CPU features; `libxl_create.c:468` defaults `nested_hvm` to `false`).

- **Decisive lab observation:**
  On an HVM domain configured with nested HVM enabled, triggering the `p2m_get_page_from_gfn` slow path while `nestedhvm_is_n2(v)` is true triggers `ASSERT(gfn_locked_by_me(p2m, gfn))` at `xen/arch/x86/mm/p2m.c:341` on a debug hypervisor, or leaves `nested_p2m[i]->lock` permanently held (`hostp2m->defer_flush == UINT_MAX`) causing CPU spinlock hang on subsequent `p2m_flush_nestedp2m` on a release hypervisor.

- **Duplicate search:**
  - Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen` `119f9b8f47`, `git log -L :p2m_get_page_from_gfn:xen/arch/x86/mm/p2m.c`): latest commit `a8325f981c` ("x86/P2M: synchronize fast and slow paths of p2m_get_page_from_gfn()") left line 416 `put_gfn(p2m->domain, gfn_x(gfn));` unchanged; unfixed upstream.
  - `xsa-history.tsv`: no XSA on `p2m.c` addresses `put_gfn` vs `p2m_put_gfn` in `p2m_get_page_from_gfn`.
  - Tracker grep (`ssh aws`, `/srv/qubes-lab/tracker/`): `XF44-0059/FINDINGS.md:16` noted a `paging_lock` -> `pod_lock` lock-order issue through `get_page_from_gfn` (`hostp2m`), not the `p2m` vs `hostp2m` unlock mismatch in `p2m_get_page_from_gfn`. No duplicate found.

- **Comparison with `r43`:**
  Identical code is present in `r43` at `xen/arch/x86/mm/p2m.c:399-401` (`get_gfn_type_access(p2m, ...)` paired with `put_gfn(p2m->domain, gfn_x(gfn))`).

- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/mm/p2m.c:p2m_get_page_from_gfn` and `query --tree r44 "get_gfn_type_access locked on p2m then put_gfn unlocking hostp2m"`, plus full grep of `get_gfn_type_access(` across `xen/arch/x86/`:
    - `xen/arch/x86/include/asm/p2m.h:561` (`get_page_from_gfn`): passes `p2m_get_hostp2m(d)`, clean.
    - `xen/arch/x86/mm/guest_walk.c:534` (`map_domain_gfn`) and `xen/arch/x86/mm/hap/guest_walk.c:35` (`hap_p2m_ga_to_gfn`): delegate to `p2m_get_page_from_gfn(p2m, ...)`, so they are callers of this defect rather than separate bugs.
    - `xen/arch/x86/mm/hap/nested_hap.c:115` (`nestedhap_walk_L0_p2m`): pairs `get_gfn_type_access(p2m, ...)` with `p2m_put_gfn(p2m, ...)` (`nested_hap.c:139`), clean.
    - `xen/arch/x86/mm/altp2m.c:267,626` (`p2m_altp2m_get_or_propagate`, `p2m_altp2m_propagate_change`): pair `get_gfn_type_access` with `p2m_unlock(ap2m)` (+ caller `p2m_put_gfn(ap2m)` in `hvm.c:2045`) and `p2m_put_gfn(p2m, gfn)` (`altp2m.c:635,638`), clean.
    - `xen/arch/x86/mm/p2m.c:1845` (`audit_p2m`): pairs `get_gfn_type_access(p2m, ...)` with `p2m_put_gfn(p2m, ...)` (`p2m.c:1860`), clean.

- **Optional feature / parameter defaults in Qubes:**
  - `nested_hvm`: defaults to `false` in `tools/libs/light/libxl_create.c:468` (`libxl_defbool_setdefault(&b_info->nested_hvm, false)`), and `qubes-core-admin/templates/libvirt/xen.xml:25-27` explicitly disables `vmx` and `svm` CPU features. Guest writes to `HVM_PARAM_NESTEDHVM` fail with `-EINVAL` in `hvm_allow_set_param` (`xen/arch/x86/hvm/hvm.c:4166,4170`), so the guest cannot enable it.

- **Ratings:**
  - `defect: high` — `get_gfn_type_access(p2m, ...)` followed two lines later by `put_gfn(p2m->domain, ...)` unconditionally unlocks the wrong `p2m_domain` whenever `p2m != hostp2m`.
  - `trigger under Qubes defaults: low` — reaching `p2m_get_page_from_gfn` with `p2m != hostp2m` requires `nested_hvm` enabled, which is off by default in Qubes and not guest-modifiable.

## LEAD X44-0124-02 | xen/arch/x86/mm/p2m.c:752 | p2m_add_page error exit leaves live P2M mapping with wiped M2P entry

- **Consequences:**
  - (`shown`) When `p2m_add_page` overwrites an existing RAM GFN `gfn` (`omfn`) with a page `mfn` that is already mapped elsewhere in the same domain at `ogfn`, Loop 1 (`p2m.c:705`) sets `M2P[omfn] = INVALID_M2P_ENTRY` before Loop 2 (`p2m.c:751`) calls `p2m_remove_entry(p2m, ogfn, omfn_alias, 0)`. If `p2m_remove_entry` fails (for example returning `-ENOMEM` when splitting a 2M superpage at `ogfn` while the domain's HAP paging pool is exhausted), line 752 jumps via `goto out;` past the M2P rollback loop (`p2m.c:777-796`), leaving `omfn` mapped read-write at `gfn` in the P2M while `get_gpfn_from_mfn(mfn_x(omfn))` remains `INVALID_M2P_ENTRY`.
  - (`shown`) Under Qubes defaults (grant table v1), an unprivileged HVM or PVH qube reaches this path via a self-grant `GNTTABOP_map_grant_ref` (`ld == rd`). Wiping `M2P[omfn]` on `d->shared_info` or a grant table shared frame breaks the single-GFN invariant relied on by `xenmem_add_to_physmap_one` (`xen/arch/x86/mm/p2m.c:2051-2089`): `old_gfn = get_gpfn_from_mfn(mfn_x(mfn))` reads `INVALID_M2P_ENTRY`, skipping `p2m_remove_page(d, _gfn(old_gfn), mfn, PAGE_ORDER_4K)` (`p2m.c:2087-2088`) and installing a second concurrent read-write P2M mapping to the special page. Wiping `M2P[omfn]` on a normal RAM page causes subsequent `XENMEM_exchange` on that page (`xen/common/memory.c:859-863`) to look up `INVALID_GFN` and call `domain_crash(d)`.
  - (`shown`) On systems where grant table v2 is allowed (`gnttab=max-ver:2`), wiping `M2P` on a mapped grant v2 status frame (`XENMAPSPACE_grant_table` with `XENMAPIDX_grant_table_status`) and then invoking `GNTTABOP_set_version` (`version = 1`, `xen/common/grant_table.c:3335-3336` -> `gnttab_unpopulate_status_frames`, `grant_table.c:1853-1910`) causes `gnttab_get_frame_gfn(gt, true, i)` (`xen/arch/x86/include/asm/grant_table.h:35-40`) to return `INVALID_GFN`, skipping `guest_physmap_remove_page` (`grant_table.c:1866-1868`) and calling `free_xenheap_page(gt->status[i])` (`grant_table.c:1906`) while the guest retains a live read-write EPT/NPT mapping to the freed Xen heap page.

- **Path from attacker to line:**
  1. An HVM or PVH qube invokes `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref, ...)` targeting its own `domid` (`ld == rd`) and a grant entry referencing an MFN `M1` inside a 2M superpage (`ogfn`, created via `XENMEM_populate_physmap` with `extent_order = 9`, allowed by `CONFIG_DOMU_MAX_ORDER = PAGETABLE_ORDER` at `xen/arch/x86/include/asm/config.h:18`), with `host_addr` pointing to `gfn << PAGE_SHIFT` where `gfn` currently maps `omfn` (`p2m_ram_rw`).
  2. `map_grant_ref` (`xen/common/grant_table.c:1046-1228`) allows `rd == ld` under dummy XSM (`xsm_grant_mapref`, `grant_table.c:1053`), pins `M1`, and calls `create_grant_host_mapping` -> `create_grant_p2m_mapping` (`xen/arch/x86/hvm/grant_table.c:15-30`), which calls `p2m_add_page(current->domain, _gfn(addr >> PAGE_SHIFT), frame, PAGE_ORDER_4K, p2mt)`.
  3. `p2m_add_page` (`xen/arch/x86/mm/p2m.c:656-706`) sees `p2m_is_ram(ot)` at `gfn` and executes `set_gpfn_from_mfn(mfn_x(omfn), INVALID_M2P_ENTRY)` (`p2m.c:705`).
  4. Loop 2 (`p2m.c:720-753`) sees `owner == d` and `ogfn != gfn` for `M1`, and calls `p2m_remove_entry(p2m, ogfn, omfn, 0)` (`p2m.c:751`) -> `p2m_set_entry` (`p2m.c:579`) -> `ept_set_entry` / `p2m_pt_set_entry` -> `ept_split_super_page` / `p2m_next_level` -> `p2m_alloc_ptp` (`p2m.c:455`). When the domain's HAP paging pool (`d->arch.paging.freelist`, default 256 pages in `hap.c:476`, scaled by `libxl` ~1-4 MB) has been depleted by sparse 4K P2M allocations across distant GFNs, `p2m_alloc_ptp` returns `INVALID_MFN`, `p2m_remove_entry` returns `-ENOMEM`, and `p2m.c:752` executes `goto out;`.

- **Attacker-controlled inputs and defect (quoted from `r44`):**
  The guest controls `gfn` (`op->host_addr >> PAGE_SHIFT`), `mfn` (`frame` via self-grant ref pointing into a 2M superpage at `ogfn`), and its own P2M layout (depleting its HAP paging pool via `XENMEM_add_to_physmap` / `XENMEM_populate_physmap` at sparse GFNs). `xen/arch/x86/mm/p2m.c:702-756`:
  ```c
          else if ( p2m_is_ram(ot) && !p2m_is_paged(ot) )
          {
              ASSERT(mfn_valid(omfn));
              set_gpfn_from_mfn(mfn_x(omfn), INVALID_M2P_ENTRY);
          }
  ...
              omfn = p2m->get_entry(p2m, ogfn, &ot, &a, 0, NULL, NULL);
              if ( p2m_is_ram(ot) && !p2m_is_paged(ot) )
              {
                  ASSERT(mfn_valid(omfn));
                  P2M_DEBUG("old gfn=%#lx -> mfn %#lx\n",
                            gfn_x(ogfn) , mfn_x(omfn));
                  if ( mfn_eq(omfn, mfn_add(mfn, i)) &&
                       (rc = p2m_remove_entry(p2m, ogfn, omfn, 0)) )
                      goto out;
              }
  ```
  `out:` (`p2m.c:808-811`) unlocks `p2m` and returns `rc` without running the M2P/PoD restoration loop at `p2m.c:777-796` (added by XSA-389 only for `p2m_set_entry` failure).

- **Preconditions under Qubes defaults:**
  Any HVM or PVH qube (`paging_mode_translate(d)` true, `CONFIG_HVM=y`, `CONFIG_GRANT_TABLE=y`, `CONFIG_XSM` unset). Reaching the `goto out` M2P-clobber and special-page dual-GFN aliasing requires only default Qubes settings. Escalating that M2P wipe into `free_xenheap_page` use-after-free via `gnttab_unpopulate_status_frames` additionally requires grant table v2 (`max_grant_version == 2`), which Qubes disables by default in `Patch1015` (`1015-gnttab-disable-grant-tables-v2-by-default.patch`); could not establish from source review alone whether any non-status xenheap/domheap lifecycle path reachable under grant v1 frees a still-mapped special page solely via M2P lookup before domain destruction.

- **Decisive lab observation:**
  In a default PVH or HVM qube that exhausts its HAP paging pool and issues a self-grant `GNTTABOP_map_grant_ref` from a 2M-backed GFN onto an existing 4K RAM GFN `G_target`, `GNTTABOP_map_grant_ref` fails with `GNTST_general_error` while `G_target` remains readable/writable in the guest and `get_gpfn_from_mfn(mfn_x(G_target_mfn))` becomes `INVALID_M2P_ENTRY` (observable via subsequent `XENMEM_add_to_physmap` creating a duplicate live GFN alias of `shared_info` or a grant shared frame without unmapping `G_target`).

- **Duplicate search:**
  - Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen` `119f9b8f47`, `git log -L :p2m_add_page:xen/arch/x86/mm/p2m.c`): lines 705 and 750-752 (`if ( mfn_eq(...) && (rc = p2m_remove_entry(...)) ) goto out;`) are unchanged in `119f9b8f47`; unfixed upstream.
  - `xsa-history.tsv`: XSA-389 (`74a11c43fd7e`, "x86/P2M: deal with partial success of p2m_set_entry()") added the M2P/PoD rollback loop at `p2m.c:771-797` for `p2m_set_entry()` failures, but overlooked the `goto out;` exit at `p2m.c:752` (and the `dom_cow` early return at `p2m.c:732`).
  - Tracker grep (`ssh aws`, `/srv/qubes-lab/tracker/`): `XF44-0092` reported post-write errors in `create_grant_p2m_mapping` after `p2m_set_entry` wrote the new entry; `XEN-11325` covered legacy ioreq page re-insertion; `EXP-U67/covered-clean.md` marked `create_grant_p2m_mapping` clean. None report `p2m_add_page` Loop 2 `goto out` leaving Loop 1's `INVALID_M2P_ENTRY` unrolled back.

- **Comparison with `r43`:**
  Identical code is present in `r43` (`xen/arch/x86/mm/p2m.c:687,733-734`).

- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/mm/p2m.c:p2m_add_page` and `query --tree r44 "clear m2p entry before removing old p2m mapping then error exit without restoring m2p"`:
    - `xen/arch/x86/mm/p2m.c:538` (`p2m_remove_entry`): wipes M2P at `p2m.c:573`, then immediately calls `p2m_set_entry` with no intervening error return and restores M2P on `p2m_set_entry` failure (`p2m.c:589-597`), clean.
    - `xen/arch/x86/mm/p2m.c:1059` (`set_typed_p2m_entry`): updates M2P only *after* `p2m_set_entry` succeeds (or per-page for the succeeded prefix on partial failure, `p2m.c:1117-1158`), clean.
    - `xen/arch/x86/mm/p2m.c:1992` (`xenmem_add_to_physmap_one`) and `p2m.c:1903` (`p2m_add_foreign`): delegate M2P updates to `p2m_remove_page` / `p2m_add_page` / `set_foreign_p2m_entry`, no pre-wipe before an early exit.
    - `xen/arch/x86/mm/p2m.c:1327` (`set_shared_p2m_entry`, `CONFIG_MEM_SHARING` not built): wipes M2P at `p2m.c:1353` and does not restore it if `p2m_set_entry` at `p2m.c:1356` fails (`not-built` in Qubes `xen/.config`).

- **Optional feature / parameter defaults in Qubes:**
  - `CONFIG_DOMU_MAX_ORDER`: `9` (`PAGE_ORDER_2M`, `xen/arch/x86/include/asm/config.h:18`), not overridden on Qubes `CONFIG_CMDLINE` (`xen/.config:60` and `xen.spec.in:772-783`); guest cannot raise `domu_max_order`.
  - `opt_gnttab_max_version`: `1` in Qubes due to `Patch1015` (`1015-gnttab-disable-grant-tables-v2-by-default.patch`, `xen/common/grant_table.c:186` `#define GNTTAB_MAX_VERSION 1`), unless dom0 boots Xen with `gnttab=max-ver:2`; guest cannot override `gt->max_version` (`grant_table.c:3239`).

- **Ratings:**
  - `defect: high` — `p2m_add_page` mutates global M2P state in Loop 1 and exits via `goto out;` in Loop 2 on `p2m_remove_entry` error without restoring M2P, directly violating P2M/M2P consistency (an incomplete XSA-389 rollback).
  - `trigger under Qubes defaults: high` — any default HVM or PVH qube can trigger the `p2m_remove_entry` `-ENOMEM` exit and corrupt M2P / create duplicate special-page P2M aliases using standard `XENMEM_*` and self-grant `GNTTABOP_map_grant_ref` hypercalls (while the grant-v2 status-frame `free_xenheap_page` UAF escalation is blocked under Qubes defaults by `Patch1015`).

## LEAD X44-0124-03 | xen/arch/x86/mm/p2m.c:1411 | p2m_flush_table_locked frees altp2m EPT page tables without EPT TLB synchronization

- **Consequences:**
  - (`shown`) When `p2m_flush_table_locked` is invoked on an active `altp2m` table, `nestedhvm_enabled(d)` is false (Xen forbids enabling both `altp2m` and `nestedhvm` at `xen/arch/x86/hvm/hvm.c:4291`), so lines 1411-1412 perform no TLB shootdown before lines 1419-1424 free every non-root EPT page-table page directly to `d->arch.paging.free_page(d, pg)` (bypassing `p2m_free_ptp` and its XSA-480 `p2m_tlb_flush_sync`). When called via `p2m_altp2m_propagate_change` -> `p2m_reset_altp2m` (`xen/arch/x86/mm/altp2m.c:331,607,619`), the domain is **not** paused, and `p2m_reset_altp2m` (`altp2m.c:337-338`) calls `ept_p2m_uninit(p2m); ept_p2m_init(p2m);`, which sets `cpumask_setall(ept->invalidate)` without setting `p2m->need_flush` or sending any IPI (`ept_sync_domain_mask`), while also freeing and reallocating `p2m->ept.invalidate` concurrently with running vCPUs.
  - (`inferred`) A sibling vCPU concurrently executing on another physical CPU with that `altp2m`'s `EPTP` active retains hardware EPT paging-structure and TLB cache entries referencing the freed paging-pool pages after `p2m_reset_altp2m` unlocks `p2m`, allowing the hardware EPT walker to traverse recycled paging-pool pages (the XSA-480 bug class) or racing `vmx_vmenter_helper` against `free_cpumask_var(ept->invalidate)`.

- **Path from attacker to line:**
  1. On an HVM domain with `altp2m` enabled (`XEN_ALTP2M_mixed` or an active `altp2m` view populated with a remapped GFN), vCPU 1 runs in guest mode on `altp2m[i]` while vCPU 0 drops a host P2M page inside `[p2m->min_remapped_gfn, p2m->max_remapped_gfn]` via `XENMEM_decrease_reservation` / `guest_remove_page` -> `p2m_remove_page` -> `p2m_remove_entry` -> `p2m_set_entry` (`mfn = INVALID_MFN`).
  2. `ept_set_entry` (`xen/arch/x86/mm/p2m-ept.c:997-999`) calls `p2m_altp2m_propagate_change(d, _gfn(gfn), INVALID_MFN, order, p2mt, p2ma)`.
  3. `p2m_altp2m_propagate_change` (`xen/arch/x86/mm/altp2m.c:601-620`) sees `mfn_eq(mfn, INVALID_MFN)` overlapping `[min_remapped_gfn, max_remapped_gfn]` and calls `p2m_reset_altp2m(d, i, ALTP2M_RESET)` (`altp2m.c:321-344`) without pausing `d`.
  4. `p2m_reset_altp2m` acquires `p2m_lock(p2m)` and calls `p2m_flush_table_locked(p2m)` (`xen/arch/x86/mm/p2m.c:1384-1426`).

- **Attacker-controlled inputs and defect (quoted from `r44`):**
  The guest controls `XENMEM_decrease_reservation` GFN removal on vCPU 0 (and, in `XEN_ALTP2M_mixed` mode, `HVMOP_altp2m_*` view activation and GFN remapping) while vCPU 1 executes concurrently. `xen/arch/x86/mm/p2m.c:1410-1425`:
  ```c
      /* Make sure nobody else is using this p2m table */
      if ( nestedhvm_enabled(d) )
          nestedhvm_vmcx_flushtlb(p2m);

      /* Zap the top level of the trie */
      mfn = pagetable_get_mfn(p2m_get_pagetable(p2m));
      clear_domain_page(mfn);

      /* Free the rest of the trie pages back to the paging pool */
      top = mfn_to_page(mfn);
      while ( (pg = page_list_remove_head(&p2m->pages)) )
      {
          if ( pg != top )
              d->arch.paging.free_page(d, pg);
      }
      page_list_add(top, &p2m->pages);
  ```
  And in caller `p2m_reset_altp2m` (`xen/arch/x86/mm/altp2m.c:329-343`):
  ```c
      p2m_lock(p2m);
      p2m_flush_table_locked(p2m);
      if ( reset_type == ALTP2M_DEACTIVATE )
          p2m_free_logdirty(p2m);
      /* Uninit and reinit ept to force TLB shootdown */
      ept_p2m_uninit(p2m);
      ept_p2m_init(p2m);
      ...
      p2m_unlock(p2m);
  ```
  Contrary to the comment in `p2m_reset_altp2m`, `ept_p2m_uninit` + `ept_p2m_init` (`xen/arch/x86/mm/p2m-ept.c:1438-1488`) does not call `ept_sync_domain` or set `p2m->need_flush`, so `p2m_unlock(p2m)` sends no IPI, and `p2m->pages` were already returned to the paging pool before the top-level clear was ever synchronized across PCPUs.

- **Preconditions under Qubes defaults:**
  Requires an HVM domain on Intel VMX (`CONFIG_ALTP2M=y`, built in `r44`) with `altp2m` enabled by the toolstack (`HVM_PARAM_ALTP2M != XEN_ALTP2M_disabled` and `nr_altp2m > 0`) and an active remapped `altp2m` view. Under Qubes defaults, `altp2m` is disabled (`nr_altp2m == 0`).

- **Decisive lab observation:**
  On a multi-vCPU HVM domain with `altp2m` enabled and an active remapped `altp2m` view on vCPU 1, dropping a remapped GFN via `XENMEM_decrease_reservation` on vCPU 0 runs `p2m_flush_table_locked` and frees `altp2m` EPT pages to `d->arch.paging.freelist` with zero `on_selected_cpus` shootdown IPIs sent to vCPU 1's PCPU (and `ept_p2m_uninit` frees `p2m->ept.invalidate` while vCPU 1 is unpaused).

- **Duplicate search:**
  - Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen` `119f9b8f47`, `git log -L :p2m_flush_table_locked:xen/arch/x86/mm/p2m.c`): lines 1411-1424 of `p2m.c` and `p2m_reset_altp2m` in `altp2m.c` still lack EPT TLB synchronization before freeing `p2m->pages`; unfixed upstream.
  - `xsa-history.tsv`: XSA-480 (`4bc2e5333abb`, Feb 2026, "x86/p2m: issue a sync flush before freeing paging pages") added `p2m_tlb_flush_sync(p2m)` to `p2m_free_ptp()` (`p2m.c:486`), but missed `p2m_flush_table_locked()` (`p2m.c:1419-1424`), which frees `p2m->pages` directly via `d->arch.paging.free_page(d, pg)` without calling `p2m_free_ptp` or `ept_sync_domain`.
  - Tracker grep (`ssh aws`, `/srv/qubes-lab/tracker/`): no matches for `p2m_flush_table_locked` or `p2m_reset_altp2m` in tracker findings.

- **Comparison with `r43`:**
  Identical code is present in `r43` (`xen/arch/x86/mm/p2m.c:1357-1399`).

- **Variants (`xenidx.py`):**
  - `similar r44:xen/arch/x86/mm/p2m.c:p2m_flush_table_locked` and `query --tree r44 "free p2m page table pages back to paging pool without flushing EPT TLB"`:
    - `xen/arch/x86/mm/p2m.c:475` (`p2m_free_ptp`): calls `p2m_tlb_flush_sync(p2m)` at line 486 (fixed by XSA-480), clean.
    - `xen/arch/x86/mm/p2m-basic.c:148` (`p2m_teardown`): frees `p2m->pages` directly via `d->arch.paging.free_page(d, pg)` (`p2m-basic.c:179`), only called during domain destruction (`domain_relinquish_resources` / `complete_domain_destroy` when all vCPUs are already paused/dead) or failed `p2m_init`, clean.
    - `xen/arch/x86/mm/p2m-pt.c:188` (`p2m_free_entry`) and `p2m-ept.c:229` (`ept_free_entry`): free via `p2m_free_ptp`, which runs `p2m_tlb_flush_sync`, clean.

- **Optional feature / parameter defaults in Qubes:**
  - `CONFIG_ALTP2M`: compiled in (`default y` when `INTEL_VMX=y` at `xen/arch/x86/hvm/Kconfig:66-68`; `p2m_flush_table_locked` has `built=yes`).
  - `altp2m` domain parameter (`HVM_PARAM_ALTP2M` / `nr_altp2m`): defaults to disabled (`LIBXL_ALTP2M_MODE_DISABLED` and `altp2m_count = 0` in `tools/libs/light/libxl_create.c:484-492`), and `qubes-core-admin` sets no `altp2m` domain option. Guest attempts to set `HVM_PARAM_ALTP2M` are rejected with `-EEXIST` in `hvm_allow_set_param` (`xen/arch/x86/hvm/hvm.c:4155-4157`) and gated by `xsm_hvm_param_altp2mhvm(XSM_PRIV, d)` (`hvm.c:4287`), so a guest cannot enable it.

- **Ratings:**
  - `defect: high` — frees active `altp2m` EPT page-table pages back to the paging pool on an unpaused multi-vCPU domain without flushing EPT TLBs (missed site of the XSA-480 bug class, compounded by unpaused `ept_p2m_uninit`/`ept_p2m_init` in `p2m_reset_altp2m`).
  - `trigger under Qubes defaults: low` — `altp2m` is disabled by default for all Qubes domains and cannot be enabled by an untrusted guest or stub domain.
