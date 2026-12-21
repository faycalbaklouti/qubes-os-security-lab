# Findings — X44-0116 (`r44`)

Files in chunk:
- `xen/arch/x86/mm/altp2m.c:1-799` (23 functions)
- `xen/arch/x86/mm/guest_walk.c:1-588` (3 functions)
- `xen/arch/x86/mm/guest_walk_2.c:1-2`, `guest_walk_3.c:1-2`, `guest_walk_4.c:1-2`

---

## LEAD X44-0116-01 | xen/arch/x86/mm/altp2m.c:337 | p2m_reset_altp2m frees and reallocates ept->invalidate without synchronizing with lockless vmx_vmenter_helper, ignores ept_p2m_init ENOMEM, and frees EPT pages without synchronous TLB shootdown

- **Consequences**:
  - (`shown`) **Xen heap use-after-free read and bit-clear write on `ept->invalidate`**: on Qubes builds (`CONFIG_NR_CPUS=256 > 2 * BITS_PER_LONG`), `cpumask_var_t ept->invalidate` is a heap pointer (`cpumask_t *`). `p2m_reset_altp2m()` calls `ept_p2m_uninit(p2m)` -> `free_cpumask_var(ept->invalidate)` -> `xfree(ept->invalidate)` without pausing vCPUs or zeroing the pointer, and then calls `ept_p2m_init(p2m)` -> `_xzalloc(...)`. Other running vCPUs of domain `d` concurrently execute `vmx_vmenter_helper()` locklessly, calling `cpumask_test_cpu(cpu, ept->invalidate)` and `cpumask_clear_cpu(cpu, ept->invalidate)` on the freed/reallocated Xen heap object.
  - (`shown`) **Hypervisor NULL-pointer dereference (host crash) on `ept_p2m_init()` `-ENOMEM`**: `p2m_reset_altp2m()` ignores the `int` return value of `ept_p2m_init(p2m)`. If `zalloc_cpumask_var(&ept->invalidate)` fails under memory pressure, `ept->invalidate` is left `NULL`, causing a Xen NULL dereference on the next `vmx_vmenter_helper()` (`vmx.c:5007`) or `ept_sync_domain_prepare()` (`p2m-ept.c:1259`).
  - (`shown`) **Stale EPT paging-structure cache / freed HAP page use-after-free**: `p2m_reset_altp2m()` calls `p2m_flush_table_locked(p2m)`, which clears the root EPT page and frees all intermediate EPT pages back to the domain's HAP paging pool (`d->arch.paging.free_page(d, pg)`) without issuing an `ept_sync_domain()` IPI to running vCPUs (`p2m_flush_table_locked()` only flushes when `nestedhvm_enabled(d)`, which is mutually exclusive with altp2m). `ept_p2m_init()` only sets `cpumask_setall(ept->invalidate)` lazily for future VM entries rather than shooting down vCPUs currently in non-root mode.

- **Path from the attacker to the line**:
  1. When altp2m is active on an HVM domain `d`, a guest-triggered host P2M update (e.g., `XENMEM_decrease_reservation` / `XENMEM_remove_from_physmap` / `XENMEM_add_to_physmap` / grant unmap) invokes `p2m_remove_page()` -> `p2m_remove_entry()` -> `p2m_set_entry()` (`xen/arch/x86/mm/p2m.c:579`) -> `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:999`).
  2. `ept_set_entry()` calls `p2m_altp2m_propagate_change(d, _gfn(gfn), INVALID_MFN, order, p2mt, p2ma)` (`xen/arch/x86/mm/altp2m.c:575`) while domain `d` is **not** paused and other vCPUs of `d` are executing.
  3. If the unmapped GFN falls inside `[p2m->min_remapped_gfn, p2m->max_remapped_gfn]` (previously populated via `HVMOP_altp2m_change_gfn` from a stubdom in `external`/`limited`/`mixed` mode or the guest itself in `mixed` mode), `p2m_altp2m_propagate_change()` calls `p2m_reset_altp2m(d, i, ALTP2M_RESET)` (`xen/arch/x86/mm/altp2m.c:607` and `:619`).
  4. `p2m_reset_altp2m()` executes `p2m_flush_table_locked(p2m)` (`altp2m.c:331`), `ept_p2m_uninit(p2m)` (`altp2m.c:337`), and `ept_p2m_init(p2m)` (`altp2m.c:338`).
  5. Concurrently, another vCPU of `d` enters `vmx_vmenter_helper()` (`xen/arch/x86/hvm/vmx/vmx.c:4997-5014`), which reads `currd->arch.altp2m_eptp[i]` and `currd->arch.altp2m_p2m[i]->ept.invalidate` with no `altp2m_list_lock` and no `p2m_lock`.

- **What the attacker controls and what goes wrong**:
  - An authorized altp2m caller (stubdom in `external`/`limited`/`mixed`, or guest in `mixed`) first sets a remapped GFN via `HVMOP_altp2m_change_gfn`, establishing `min_remapped_gfn <= new_gfn <= max_remapped_gfn`. Thereafter, any vCPU of the HVM guest can repeatedly trigger host P2M unmaps of GFNs in `[min_remapped_gfn, max_remapped_gfn]` while sibling vCPUs execute VM exits/entries through `vmx_vmenter_helper()`.
  - Quoted code (`xen/arch/x86/mm/altp2m.c:321-344`):
    ```c
    static void p2m_reset_altp2m(struct domain *d, unsigned int idx,
                                 enum altp2m_reset_type reset_type)
    {
        struct p2m_domain *p2m;

        ASSERT(idx < d->nr_altp2m);
        p2m = d->arch.altp2m_p2m[array_index_nospec(idx, d->nr_altp2m)];

        p2m_lock(p2m);

        p2m_flush_table_locked(p2m);

        if ( reset_type == ALTP2M_DEACTIVATE )
            p2m_free_logdirty(p2m);

        /* Uninit and reinit ept to force TLB shootdown */
        ept_p2m_uninit(p2m);
        ept_p2m_init(p2m);

        p2m->min_remapped_gfn = gfn_x(INVALID_GFN);
        p2m->max_remapped_gfn = 0;

        p2m_unlock(p2m);
    }
    ```
  - Quoted `ept_p2m_uninit` / `ept_p2m_init` (`xen/arch/x86/mm/p2m-ept.c:1472-1488`):
    ```c
        if ( !zalloc_cpumask_var(&ept->invalidate) )
            return -ENOMEM;

        cpumask_setall(ept->invalidate);

        return 0;
    }

    void ept_p2m_uninit(struct p2m_domain *p2m)
    {
        struct ept_data *ept = &p2m->ept;
        free_cpumask_var(ept->invalidate);
    }
    ```
  - Quoted `free_cpumask_var` (`xen/include/xen/cpumask.h:308-347`, active because `xen/.config` sets `CONFIG_NR_CPUS=256 > 2 * BITS_PER_LONG`):
    ```c
    #if NR_CPUS > 2 * BITS_PER_LONG
    typedef cpumask_t *cpumask_var_t;
    ...
    static inline void free_cpumask_var(cpumask_var_t mask)
    {
        xfree(mask);
    }
    ```
  - Quoted concurrent lockless reader/writer (`xen/arch/x86/hvm/vmx/vmx.c:4997-5014`):
    ```c
            if ( altp2m_active(currd) )
            {
                unsigned int i;

                for ( i = 0; i < currd->nr_altp2m; ++i )
                {
                    if ( currd->arch.altp2m_eptp[i] == mfn_x(INVALID_MFN) )
                        continue;

                    ept = &currd->arch.altp2m_p2m[i]->ept;
                    if ( cpumask_test_cpu(cpu, ept->invalidate) )
                    {
                        cpumask_clear_cpu(cpu, ept->invalidate);
                        inv++;
                        single = ept;
                    }
                }
            }
    ```
  - Quoted `p2m_flush_table_locked` (`xen/arch/x86/mm/p2m.c:1410-1424`):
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
    ```

- **Preconditions under Qubes defaults**:
  - Requires Xen booted with `altp2m=1` (`opt_altp2m_enabled`, false by default) AND the HVM domain created with `altp2m` enabled (`d->nr_altp2m > 0`, `HVM_PARAM_ALTP2M != XEN_ALTP2M_disabled`, `altp2m_active(d) == true`) on an Intel VMX/EPT host with `CONFIG_NR_CPUS > 128` (Qubes sets `CONFIG_NR_CPUS=256`).
  - Domain type: multi-vCPU HVM domain (with a stubdom in `external`/`limited`/`mixed` mode or the guest itself in `mixed` mode to install at least one remapped GFN).
  - XSM: XSM is disabled (`# CONFIG_XSM is not set`); `xsm_hvm_altp2mhvm_op` (`xen/include/xsm/dummy.h:562-580`) permits the stubdom (`XSM_DM_PRIV`) in `external`/`limited`/`mixed` modes and the guest itself (`XSM_TARGET`) in `mixed` mode.
  - Under Qubes OS defaults, `altp2m` is off at both boot and domain creation, so this code is unreachable by default.

- **Decisive observation for a lab test**:
  - On a Xen build with `CONFIG_NR_CPUS=256` and `altp2m=1` (e.g., instrumented with KASAN/poison-on-free in `xfree` or a debug check in `vmx_vmenter_helper`), enable altp2m on a 2-vCPU HVM domain, remap one GFN in an altp2m view, and run concurrent host P2M unmap/remap cycles on vCPU 0 (triggering `p2m_altp2m_propagate_change -> p2m_reset_altp2m`) while vCPU 1 performs rapid VM exits/entries; observe `vmx_vmenter_helper` accessing a poisoned/freed `ept->invalidate` cpumask allocation (or crashing on `NULL` if `zalloc_cpumask_var` is fault-injected to fail).

- **Duplicate search**:
  - Upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 321,344:xen/arch/x86/mm/altp2m.c` shows the last commit touching `p2m_reset_altp2m` was `06cf6cdab4` (*"xen: Make the maximum number of altp2m views configurable for x86"*, Aug 2025); `ept_p2m_uninit`/`ept_p2m_init` are unchanged and unfixed upstream.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/mm/altp2m.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no advisory, proof, or prior lane finding covers `p2m_reset_altp2m()`'s `ept->invalidate` UAF or ignored `ept_p2m_init()` failure (XF44-0038 covers `do_altp2m_op` vs `hap_teardown` and `set_domain_state` races in `hvm.c`, which are distinct).

- **Comparison with `r43`**:
  - Identical defect in `r43` at `xen/arch/x86/mm/altp2m.c:304-327` (`ept_p2m_uninit` at `:320`, `ept_p2m_init` at `:321`), with identical `CONFIG_NR_CPUS=256` in `r43/xen/.config` (only the bounds macro changed from `MAX_ALTP2M` to `d->nr_altp2m`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/altp2m.c:p2m_reset_altp2m -k 10` and `xenidx.py query --tree r44 "free_cpumask_var and zalloc_cpumask_var reset p2m without pausing vcpus or checking ENOMEM" -k 8`:
    - Checked `p2m_flush_altp2m` (`altp2m.c:346-360`), `p2m_destroy_altp2m_by_id` (`altp2m.c:452-488`), and all callers of `ept_p2m_init`/`ept_p2m_uninit` across `r44`:
      - `p2m-basic.c:44` checks `ret = ept_p2m_init(p2m)` and only calls `ept_p2m_uninit(p2m)` at `p2m-basic.c:76` during final domain teardown (`p2m_free_one`).
      - `p2m_destroy_altp2m_by_id` pauses the domain (`domain_pause_except_self`) and checks `!active_vcpus` before calling `p2m_reset_altp2m`, though it still ignores `ept_p2m_init()` `-ENOMEM` (leaving `ept->invalidate == NULL` if the slot is later reactivated) and does not pause `current` if self-invoked.
      - `p2m_flush_altp2m` is only called from `do_altp2m_op(HVMOP_altp2m_set_domain_state, 0)` after `domain_pause_except_self` (though without locking `altp2m_active`, tracked in XF44-0038), and still ignores `ept_p2m_init()` `-ENOMEM`.
      - `altp2m.c:337-338` is the only site in Xen that calls `ept_p2m_uninit`/`ept_p2m_init` on a live domain.

- **Optional features/modes/parameters and Qubes defaults**:
  - Xen boot parameter `altp2m`: defaults to `false` (`opt_altp2m_enabled`, `xen/arch/x86/hvm/hvm.c:108-109,202`). Not set in `qubes-vmm-xen` or `qubes-core-admin`. Guest cannot change it.
  - Per-domain `altp2m` mode (`HVM_PARAM_ALTP2M`) and `altp2m_count` (`d->nr_altp2m`): libxl defaults to `LIBXL_ALTP2M_MODE_DISABLED` and `0` (`tools/libs/light/libxl_types.idl:578-583,762-763`, `libxl_create.c:454-458`); `qubes-core-admin`, `qubes-vmm-xen`, and `qubes-core-libvirt` contain zero references to `altp2m`. Guest/stubdom cannot enable `HVM_PARAM_ALTP2M` (`hvm_allow_set_param`, `hvm.c:4155-4157` returns `-EEXIST`) or change `d->nr_altp2m` (set only at `XEN_DOMCTL_createdomain`).
  - `CONFIG_NR_CPUS`: `256` in Qubes `xen/.config` (enables heap-allocated `cpumask_var_t`). Guest cannot change it.

- **Ratings**:
  - `defect: high` — Lockless Xen heap use-after-free read/write on `ept->invalidate`, unchecked `-ENOMEM` leading to Xen NULL dereference, and freeing EPT pages without synchronous TLB shootdown on live running vCPUs.
  - `trigger under Qubes defaults: low` — Completely unreachable under Qubes OS defaults because both `opt_altp2m_enabled` (`altp2m=1`) and per-domain `altp2m` configuration are disabled and cannot be enabled by any guest, stubdom, or driver domain.

---

## LEAD X44-0116-02 | xen/arch/x86/mm/altp2m.c:543 | p2m_change_altp2m_gfn calls host-p2m p2m_remove_entry on an altp2m, wiping the global M2P while hostp2m retains the mapping (Xen heap UAF via grant v2 status frames)

- **Consequences**:
  - (`shown`) **Global M2P corruption (`INVALID_M2P_ENTRY`) while `hostp2m` retains a live RW mapping**: when `new_gfn == INVALID_GFN`, `p2m_change_altp2m_gfn()` calls `p2m_remove_entry(ap2m, old_gfn, mfn, PAGE_ORDER_4K)`. Inside `p2m_remove_entry()` (`p2m.c:569-573`), any non-special, non-shared RAM page (`p2m_ram_rw`, including guest RAM and grant table v2 status frames) has its global M2P entry overwritten via `set_gpfn_from_mfn(mfn_x(mfn), INVALID_M2P_ENTRY)` and is marked clean in global logdirty, even though `hostp2m` still maps `old_gfn -> mfn` (or `new_gfn -> mfn` if `old_gfn` was previously remapped).
  - (`shown`) **Xen heap use-after-free (live guest RW EPT mapping to freed Xen heap page)**: for a grant table v2 status frame (`alloc_xenheap_page()`, `share_xen_page_with_guest(..., SHARE_rw)`, mapped into `hostp2m` as `p2m_ram_rw` via `XENMEM_add_to_physmap(XENMAPSPACE_grant_table)`), wiping its global M2P entry to `INVALID_M2P_ENTRY` causes `gnttab_unpopulate_status_frames()` (`grant_table.c:1856-1909`, invoked on `GNTTABOP_set_version(1)`) to read `INVALID_GFN` from `gnttab_get_frame_gfn()`, skip `guest_physmap_remove_page()`, drop the sole allocation reference via `put_page_alloc_ref(pg)` (leaving `count_info & ~PGC_xen_heap == 0`), clear `page_set_owner(pg, NULL)`, and call `free_xenheap_page(gt->status[i])` while `hostp2m` still holds a live read-write EPT mapping to that MFN.

- **Path from the attacker to the line**:
  1. An authorized caller (stubdom in `external`/`limited`/`mixed` altp2m mode, or the HVM guest itself in `mixed` mode) invokes `__HYPERVISOR_hvm_op(HVMOP_altp2m)` with `a.cmd = HVMOP_altp2m_change_gfn`, `a.u.change_gfn.old_gfn = <gfn>`, and `a.u.change_gfn.new_gfn = INVALID_GFN` (`~0ULL`).
  2. `do_hvm_op()` (`xen/arch/x86/hvm/hvm.c:5175`) -> `do_altp2m_op()` (`hvm.c:4867-4874`) -> `p2m_change_altp2m_gfn()` (`xen/arch/x86/mm/altp2m.c:521-546`).
  3. At `altp2m.c:543`, `p2m_change_altp2m_gfn()` calls `p2m_remove_entry(ap2m, old_gfn, mfn, PAGE_ORDER_4K)` -> `xen/arch/x86/mm/p2m.c:571` (`set_gpfn_from_mfn(mfn_x(mfn), INVALID_M2P_ENTRY)`).
  4. Subsequently, the guest invokes `__HYPERVISOR_grant_table_op(GNTTABOP_set_version, version=1)` -> `gnttab_set_version()` (`xen/common/grant_table.c:3336`) -> `gnttab_unpopulate_status_frames()` (`grant_table.c:1856-1909`).

- **What the attacker controls and what goes wrong**:
  - The caller controls `view`, `old_gfn`, and `new_gfn = INVALID_GFN`, as well as which guest GFN holds a mapped grant v2 status frame (mapped into `hostp2m` as `p2m_ram_rw` and propagated into `ap2m` by accessing that GFN in view `idx`).
  - Quoted code (`xen/arch/x86/mm/altp2m.c:539-546`):
    ```c
        if ( gfn_eq(new_gfn, INVALID_GFN) )
        {
            mfn = ap2m->get_entry(ap2m, old_gfn, &t, &a, 0, NULL, NULL);
            rc = mfn_valid(mfn)
                 ? p2m_remove_entry(ap2m, old_gfn, mfn, PAGE_ORDER_4K)
                 : 0;
            goto out;
        }
    ```
  - Quoted `p2m_remove_entry` (`xen/arch/x86/mm/p2m.c:564-575`):
    ```c
        if ( mfn_valid(mfn) )
        {
            for ( i = 0; i < (1UL << page_order); i++ )
            {
                p2m->get_entry(p2m, gfn_add(gfn, i), &t, &a, 0, NULL, NULL);
                if ( !p2m_is_special(t) && !p2m_is_shared(t) )
                {
                    set_gpfn_from_mfn(mfn_x(mfn) + i, INVALID_M2P_ENTRY);
                    paging_mark_pfn_clean(p2m->domain, _pfn(gfn_x(gfn) + i));
                }
            }
        }
    ```
  - Quoted `gnttab_get_frame_gfn` (`xen/arch/x86/include/asm/grant_table.h:35-40`) and `gnttab_unpopulate_status_frames` (`xen/common/grant_table.c:1855-1910`):
    ```c
    #define gnttab_get_frame_gfn(gt, st, idx) ({                             \
        mfn_t mfn_ = (st) ? gnttab_status_mfn(gt, idx)                       \
                          : gnttab_shared_mfn(gt, idx);                      \
        unsigned long gpfn_ = get_gpfn_from_mfn(mfn_x(mfn_));                \
        VALID_M2P(gpfn_) ? _gfn(gpfn_) : INVALID_GFN;                        \
    })
    ```
    ```c
            struct page_info *pg = virt_to_page(gt->status[i]);
            gfn_t gfn = gnttab_get_frame_gfn(gt, true, i);

            if ( paging_mode_translate(d) )
            {
                int rc = gfn_eq(gfn, INVALID_GFN)
                         ? 0
                         : guest_physmap_remove_page(d, gfn, page_to_mfn(pg), 0);
                ...
            }

            BUG_ON(page_get_owner(pg) != d);
            put_page_alloc_ref(pg);

            if ( pg->count_info & ~PGC_xen_heap )
                ...
            page_set_owner(pg, NULL);
        }

        for ( i = 0; i < nr_status_frames(gt); i++ )
        {
            free_xenheap_page(gt->status[i]);
            gt->status[i] = NULL;
        }
    ```
  - Note also that `p2m_change_altp2m_gfn()` checks `altp2m_is_eptp_valid(d, idx)` at `altp2m.c:530` without holding `altp2m_list_lock(d)` (allowing concurrent invalidation/teardown of view `idx` before `p2m_lock(ap2m)` is acquired).

- **Preconditions under Qubes defaults**:
  - Requires `altp2m=1` boot parameter and per-domain altp2m configured (disabled under Qubes defaults).
  - For the grant v2 status frame UAF consequence specifically, also requires grant table v2 permitted (`opt_gnttab_max_version >= 2` and domain `max_grant_version >= 2`; Qubes Xen config/command line default for `gnttab=max-ver` in Qubes 4.4/4.3 is `unknown` from this chunk alone, though `xen/common/grant_table.c` defaults `opt_gnttab_max_version` to 1 unless `gnttab=max-ver:2` is set; even with grant v1 only, wiping M2P to `INVALID_M2P_ENTRY` for live guest RAM still breaks `mfn_to_gfn`/`xenmem_add_to_physmap_one` alias tracking and live migration dirty tracking).
  - XSM is disabled; stubdom (`XSM_DM_PRIV`) can invoke `HVMOP_altp2m_change_gfn` in all enabled altp2m modes, and the guest (`XSM_TARGET`) in `mixed` mode.

- **Decisive observation for a lab test**:
  - On an altp2m-enabled HVM domain with grant v2 enabled, map a grant v2 status frame at GFN `G`, access `G` in altp2m view `1` so `ap2m` populates `G -> MFN`, call `HVMOP_altp2m_change_gfn(view=1, old_gfn=G, new_gfn=INVALID_GFN)`, verify in Xen that `get_gpfn_from_mfn(MFN) == INVALID_M2P_ENTRY` while `hostp2m` still resolves `G -> MFN`, then issue `GNTTABOP_set_version(1)` and observe `free_xenheap_page` succeeding with `rc=0` while `hostp2m[G]` still maps `MFN` read-write.

- **Duplicate search**:
  - Upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 521,573:xen/arch/x86/mm/altp2m.c` shows `p2m_remove_entry(ap2m, old_gfn, mfn, PAGE_ORDER_4K)` has been unchanged since `ae7584f636` (and `06cf6cdab4` only refactored the bounds check). Not fixed upstream.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/mm/altp2m.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no hit for `p2m_change_altp2m_gfn` or M2P corruption via altp2m.

- **Comparison with `r43`**:
  - Identical defect in `r43` at `xen/arch/x86/mm/altp2m.c:528` (inside `p2m_change_altp2m_gfn`, `r43:504-558`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/altp2m.c:p2m_change_altp2m_gfn -k 10` and `xenidx.py query --tree r44 "p2m_remove_entry clears global M2P set_gpfn_from_mfn INVALID_M2P_ENTRY on alternate or secondary p2m" -k 8`:
    - Grepped every caller of `p2m_remove_entry()` across the entire `r44` tree:
      - `xen/arch/x86/mm/p2m.c:616` (`p2m_remove_page`): always passes `p2m_get_hostp2m(d)`. Clean.
      - `xen/arch/x86/mm/p2m.c:751` (`p2m_add_page`): always passes `p2m_get_hostp2m(d)`. Clean.
      - `xen/arch/x86/mm/altp2m.c:543` (`p2m_change_altp2m_gfn`): the **only** caller passing an alternate p2m (`ap2m`) to `p2m_remove_entry()`.
    - Checked `p2m_altp2m_propagate_change` (`altp2m.c:629`): uses `p2m_set_entry(p2m, ...)` directly (does not touch M2P). Clean for M2P.

- **Optional features/modes/parameters and Qubes defaults**:
  - `altp2m=1` boot parameter and per-domain altp2m mode/count: disabled under Qubes defaults (`hvm.c:108-109`, `libxl_types.idl:578-583,762-763`, `libxl_create.c:454-458`; absent from `qubes-core-admin`, `qubes-vmm-xen`, `qubes-core-libvirt`); guest cannot enable.
  - Grant table v2 (`gnttab=max-ver:2`): default max version in `qubes-vmm-xen` / `libxl` for Qubes 4.4 was not directly checked outside this chunk (`unknown`), while M2P corruption itself requires only `altp2m` enabled.

- **Ratings**:
  - `defect: high` — Clear semantic bug calling host-p2m `p2m_remove_entry()` on an altp2m, unconditionally wiping global M2P for live `hostp2m` mappings and enabling a direct Xen heap UAF when combined with grant v2 status frames.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because `altp2m` is disabled globally and per-domain.

---

## LEAD X44-0116-03 | xen/arch/x86/mm/altp2m.c:714 | p2m_set_suppress_ve_multi wraps uint64_t start from UINT64_MAX to 0 via p2m_set_suppress_ve(gfn=~0ULL), causing an infinite hypercall continuation loop

- **Consequences**:
  - (`shown`) **64-bit unsigned wraparound from `UINT64_MAX` to `0`**: when `sve->first_gfn == sve->last_gfn == UINT64_MAX` (`~0ULL`), the `while ( sve->last_gfn >= start )` loop executes iteration `UINT64_MAX`, then `++start` at `altp2m.c:714` wraps `start` from `0xffffffffffffffff` to `0`. Because `sve->last_gfn >= 0` (`UINT64_MAX >= 0`) remains true, the loop continues iterating across GFNs `0, 1, 2, ...` instead of terminating after one iteration.
  - (`shown`) **Unintended modification of `suppress_ve` on GFNs `0, 1, ...` and infinite hypercall continuation loop**: on each iteration after wraparound, `err` resets to `0`, so `p2m_set_suppress_ve_multi()` overwrites `suppress_ve` on valid GFNs starting from GFN `0` until `hypercall_preempt_check()` returns true, at which point it breaks and returns `-ERESTART`. When invoked via `HVMOP_altp2m_set_suppress_ve -> p2m_set_suppress_ve()` (`altp2m.c:649-661`), `sve` is a local stack struct whose updated `sve.first_gfn` is discarded, and `-ERESTART` propagates to `do_hvm_op()` (`hvm.c:5183-5185`), which schedules `hypercall_create_continuation(__HYPERVISOR_hvm_op, "lh", op, arg)` with the unchanged guest `a.u.suppress_ve.gfn == ~0ULL`. The hypercall therefore restarts from `~0ULL` -> `0, 1, ...` forever (never returning to the caller and repeatedly holding `p2m_lock(host_p2m)` and `p2m_lock(ap2m)`).

- **Path from the attacker to the line**:
  1. An authorized caller (stubdom in `external`/`limited`/`mixed`, or guest in `mixed`) invokes `__HYPERVISOR_hvm_op(HVMOP_altp2m)` with `a.cmd = HVMOP_altp2m_set_suppress_ve` and `a.u.suppress_ve.gfn = ~0ULL` (`UINT64_MAX`), `view = 0` or any valid altp2m index.
  2. `do_hvm_op()` (`xen/arch/x86/hvm/hvm.c:5175`) -> `do_altp2m_op()` (`hvm.c:4742-4753`, which does **not** clamp `a.u.suppress_ve.gfn`, unlike `HVMOP_altp2m_set_suppress_ve_multi` at `hvm.c:4759`) -> `p2m_set_suppress_ve()` (`xen/arch/x86/mm/altp2m.c:649-661`).
  3. `p2m_set_suppress_ve()` initializes stack-local `sve` with `first_gfn = last_gfn = UINT64_MAX` and calls `p2m_set_suppress_ve_multi(d, &sve)` (`altp2m.c:657` -> `:666-729`).
  4. At `altp2m.c:714`, `++start` wraps `UINT64_MAX` to `0`, keeping `sve->last_gfn >= start` true until `hypercall_preempt_check()` returns `-ERESTART`.
  5. `p2m_set_suppress_ve()` returns `-ERESTART` to `do_altp2m_op()` -> `do_hvm_op()` (`hvm.c:5183-5185`) -> `hypercall_create_continuation()` with unchanged guest arguments.

- **What the attacker controls and what goes wrong**:
  - The caller supplies `a.u.suppress_ve.gfn = UINT64_MAX`, `a.u.suppress_ve.view`, and `a.u.suppress_ve.suppress_ve`.
  - Quoted code (`xen/arch/x86/mm/altp2m.c:649-661` and `689-721`):
    ```c
    int p2m_set_suppress_ve(struct domain *d, gfn_t gfn, bool suppress_ve,
                            unsigned int altp2m_idx)
    {
        int rc;
        struct xen_hvm_altp2m_suppress_ve_multi sve = {
            altp2m_idx, suppress_ve, 0, 0, gfn_x(gfn), gfn_x(gfn), 0
        };

        if ( !(rc = p2m_set_suppress_ve_multi(d, &sve)) )
            rc = sve.first_error;

        return rc;
    }
    ```
    ```c
        while ( sve->last_gfn >= start )
        {
            p2m_access_t a;
            p2m_type_t t;
            mfn_t mfn;
            int err = 0;

            if ( (err = altp2m_get_effective_entry(p2m, _gfn(start), &mfn, &t, &a,
                                                   AP2MGET_query)) &&
                 !sve->first_error )
            {
                sve->first_error_gfn = start; /* Save the gfn of the first error */
                sve->first_error = err; /* Save the first error code */
            }

            if ( !err && (err = p2m->set_entry(p2m, _gfn(start), mfn,
                                               PAGE_ORDER_4K, t, a,
                                               sve->suppress_ve)) &&
                 !sve->first_error )
            {
                sve->first_error_gfn = start; /* Save the gfn of the first error */
                sve->first_error = err; /* Save the first error code */
            }

            /* Check for continuation if it's not the last iteration. */
            if ( sve->last_gfn >= ++start && hypercall_preempt_check() )
            {
                rc = -ERESTART;
                break;
            }
        }
    ```
  - Note also that `p2m_set_suppress_ve_multi()` checks `altp2m_is_eptp_valid(d, sve->view)` at `altp2m.c:677` without holding `altp2m_list_lock(d)`.

- **Preconditions under Qubes defaults**:
  - Requires `altp2m=1` boot parameter and per-domain altp2m configured (disabled under Qubes defaults).
  - Reachable by stubdom (`XSM_DM_PRIV`) in `external`/`limited`/`mixed` modes or by the HVM guest itself (`XSM_TARGET`) in `mixed` mode.

- **Decisive observation for a lab test**:
  - On an altp2m-enabled HVM domain, invoke `HVMOP_altp2m_set_suppress_ve` with `gfn = 0xffffffffffffffffULL` and `view = 1` (or `view = 0`); observe that the hypercall never returns to the caller, continuously consumes 100% vCPU time re-executing `p2m_set_suppress_ve_multi` via hypercall continuations, and mutates `suppress_ve` on low GFNs starting at `0`.

- **Duplicate search**:
  - Upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 666,729:xen/arch/x86/mm/altp2m.c` confirms `while ( sve->last_gfn >= start )` and `if ( sve->last_gfn >= ++start && hypercall_preempt_check() )` are unchanged and unfixed upstream.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/mm/altp2m.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): XF44-0038 (LEAD X44-0038-06) reported the distinct `max_phys_addr` byte-vs-GFN clamp bug in `HVMOP_altp2m_set_suppress_ve_multi` (`hvm.c:4757`). No prior finding reports the `UINT64_MAX` wraparound and infinite continuation in `p2m_set_suppress_ve` -> `p2m_set_suppress_ve_multi` (`altp2m.c:657,714`).

- **Comparison with `r43`**:
  - Identical defect in `r43` at `xen/arch/x86/mm/altp2m.c:700` (inside `p2m_set_suppress_ve_multi`, `r43:651-715`, called from `p2m_set_suppress_ve`, `r43:634-646`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/altp2m.c:p2m_set_suppress_ve_multi -k 10` and `xenidx.py query --tree r44 "loop over gfn range with hypercall_preempt_check where start increment can wrap past UINT64_MAX" -k 8`:
    - Checked `p2m_set_mem_access` (`xen/arch/x86/mm/mem_access.c:305-359`) and `p2m_set_mem_access_multi` (`mem_access.c:361-422`): both use strict `<` (`nr > start` / `start < nr` on `uint32_t`), so `++start` cannot wrap while the loop condition holds. `p2m_set_suppress_ve_multi` is the unique inclusive-`>=` wraparound defect.

- **Optional features/modes/parameters and Qubes defaults**:
  - `altp2m=1` boot parameter and per-domain altp2m mode/count: disabled under Qubes defaults (`hvm.c:108-109`, `libxl_types.idl:578-583,762-763`, `libxl_create.c:454-458`; absent from `qubes-core-admin`, `qubes-vmm-xen`, `qubes-core-libvirt`); guest cannot enable.

- **Ratings**:
  - `defect: high` — Deterministic 64-bit integer wraparound causing unintended EPT `suppress_ve` mutation across low GFNs and an infinite non-terminating hypercall continuation loop under `p2m_lock`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because `altp2m` is disabled.

---

## LEAD X44-0116-04 | xen/arch/x86/mm/altp2m.c:626 | p2m_altp2m_propagate_change probes only the first 4 KiB GFN of a superpage and only resets remapped views on INVALID_MFN, leaving stale altp2m EPT mappings

- **Consequences**:
  - (`shown`) **Skipped propagation for superpage (`page_order > 0`) unmaps/updates**: at `altp2m.c:626`, when `ept_set_entry()` updates a 2 MiB (`page_order = 9`) or 1 GiB (`page_order = 18`) range on `hostp2m`, `p2m_altp2m_propagate_change()` queries only the single base 4 KiB GFN `gfn_x(gfn)` in each altp2m view. If `ap2m[gfn]` is `INVALID_MFN` (e.g., removed via `p2m_change_altp2m_gfn(gfn, INVALID_GFN)` or never faulted while `ap2m` holds 4 KiB mappings at `gfn + 1 .. gfn + 511`), `get_gfn_type_access()` returns `INVALID_MFN`, and `p2m_altp2m_propagate_change()` skips calling `p2m_set_entry(p2m, gfn, mfn, page_order, ...)` completely. When `hostp2m` unmaps a 2 MiB MMIO BAR (`clear_mmio_p2m_entry`, `p2m.c:1236`) or reclaims a 2 MiB PoD superpage (`p2m-pod.c:813,1203`), sub-pages `gfn + 1 .. gfn + 511` remain mapped in `ap2m` pointing to the unmapped/reclaimed MFNs (stale cross-domain/MMIO EPT mappings).
  - (`shown`) **Stale remapped alias entries on non-`INVALID_MFN` host P2M overwrites**: at `altp2m.c:601`, the remapped-GFN reset branch only executes when `mfn_eq(mfn, INVALID_MFN)`. If `hostp2m` directly overwrites a GFN in `[min_remapped_gfn, max_remapped_gfn]` with a different valid MFN or changed type/access (e.g., via `p2m_add_page`, `p2m.c:758`, `set_typed_p2m_entry`, `p2m.c:1107`, or `p2m_change_type_one`, `p2m.c:838`), `p2m_altp2m_propagate_change()` takes the `else if` branch for `gfn` itself and leaves any `old_gfn -> new_gfn` alias in `ap2m` pointing to the old MFN/type.
  - (`shown`) **Triggers LEAD X44-0116-01**: lines `607` and `619` call `p2m_reset_altp2m()` without pausing domain `d`, driving the `ept->invalidate` UAF detailed in LEAD X44-0116-01.
  - (`shown`) **Note on `XF44-0092`**: if `p2m_set_entry()` at line `629` fails (e.g., `-ENOMEM`), `p2m_altp2m_propagate_change()` returns `ret` without crashing the domain; its interaction with `create_grant_p2m_mapping()` leaving an uncounted host P2M grant mapping is already tracked in `XF44-0092`.

- **Path from the attacker to the line**:
  1. On an altp2m-enabled HVM domain, a host P2M superpage update (`order = PAGE_ORDER_2M` or `PAGE_ORDER_1G`, e.g., `clear_mmio_p2m_entry()` at `p2m.c:1236`, `p2m_pod_zero_check_superpage()` / `p2m_pod_decrease_reservation()` at `p2m-pod.c:813,1203`, `p2m_add_page()` at `p2m.c:758`, or `set_typed_p2m_entry()` at `p2m.c:1107`) calls `p2m_set_entry()` -> `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:999`).
  2. `ept_set_entry()` calls `p2m_altp2m_propagate_change(d, _gfn(gfn), mfn, order, p2mt, p2ma)` (`xen/arch/x86/mm/altp2m.c:575-644`).
  3. Lines `601-603` skip resetting remapped aliases when `mfn != INVALID_MFN`; line `626` checks only `get_gfn_type_access(p2m, gfn_x(gfn), ...)` for `page_order > 0` and takes the `else` branch at line `636` whenever the first 4 KiB GFN of the superpage is unmapped in `p2m`.

- **What the attacker controls and what goes wrong**:
  - In an altp2m-enabled domain, the guest/stubdom controls which GFNs in `[gfn, gfn + (1 << page_order))` are populated or removed in `ap2m` (e.g., unmapping `gfn` via `HVMOP_altp2m_change_gfn(gfn, INVALID_GFN)` while keeping `gfn + 1 .. gfn + 511` mapped, or faulting only on `gfn + 1` while `gfn` is unmapped) and can trigger host P2M operations (`XENMEM_populate_physmap` with `extent_order = 9`, PoD reclamation, or PCI BAR unmap on a driver domain).
  - Quoted code (`xen/arch/x86/mm/altp2m.c:601-639`):
    ```c
            if ( mfn_eq(mfn, INVALID_MFN) &&
                 gfn_x(gfn) + (1UL << page_order) > p2m->min_remapped_gfn &&
                 gfn_x(gfn) <= p2m->max_remapped_gfn )
            {
                if ( !reset_count++ )
                {
                    p2m_reset_altp2m(d, i, ALTP2M_RESET);
                    last_reset_idx = i;
                }
                else
                {
                    /* At least 2 altp2m's impacted, so reset everything */
                    for ( i = 0; i < d->nr_altp2m; i++ )
                    {
                        if ( i == last_reset_idx ||
                             d->arch.altp2m_eptp[i] == mfn_x(INVALID_MFN) )
                            continue;

                        p2m_reset_altp2m(d, i, ALTP2M_RESET);
                    }

                    ret = 0;
                    break;
                }
            }
            else if ( !mfn_eq(get_gfn_type_access(p2m, gfn_x(gfn), &t, &a, 0,
                                                  NULL), INVALID_MFN) )
            {
                int rc = p2m_set_entry(p2m, gfn, mfn, page_order, p2mt, p2ma);

                /* Best effort: Don't bail on error. */
                if ( !ret )
                    ret = rc;

                p2m_put_gfn(p2m, gfn);
            }
            else
                p2m_put_gfn(p2m, gfn);
    ```

- **Preconditions under Qubes defaults**:
  - Requires `altp2m=1` boot parameter and per-domain altp2m active (disabled under Qubes defaults).
  - For the superpage unmap stale-mapping consequence, also requires a `page_order > 0` unmap/overwrite path (PoD is disabled by default in Qubes; `clear_mmio_p2m_entry` applies to domains with large PCI MMIO BARs; `XENMEM_populate_physmap` with `extent_order = 9` applies to any HVM domain).

- **Decisive observation for a lab test**:
  - On an altp2m-enabled HVM domain, populate a 2 MiB aligned range `[G, G+511]` in altp2m view `1`, remove only GFN `G` in view `1` (so `ap2m[G] == INVALID_MFN` while `ap2m[G+1..G+511]` remain mapped), then trigger a `PAGE_ORDER_2M` unmap or overwrite at `G` on `hostp2m`; observe that `p2m_altp2m_propagate_change` takes the `else` branch at line `636` and leaves `ap2m[G+1..G+511]` pointing to the old MFNs.

- **Duplicate search**:
  - Upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 575,644:xen/arch/x86/mm/altp2m.c` shows lines `601` and `626` are unchanged since `ae7584f636` (`06cf6cdab4` only changed `MAX_ALTP2M` to `d->nr_altp2m`). Not fixed upstream.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/mm/altp2m.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `XF44-0092` cites `p2m_altp2m_propagate_change()` returning `-ENOMEM` without `domain_crash()` in the context of `create_grant_p2m_mapping()`. No prior finding covers the superpage first-4K probe skip or the `mfn == INVALID_MFN`-only remapped-GFN check.

- **Comparison with `r43`**:
  - Identical defect in `r43` at `xen/arch/x86/mm/altp2m.c:586` (`mfn == INVALID_MFN` check) and `r43:611` (`get_gfn_type_access(p2m, gfn_x(gfn), ...)`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/altp2m.c:p2m_altp2m_propagate_change -k 10` and `xenidx.py query --tree r44 "propagate host p2m superpage change to alternate or nested p2m checking only first gfn" -k 8`:
    - Checked `p2m_altp2m_get_or_propagate` (`altp2m.c:248-314`): clamps `cur_order` to `*page_order` and receives `cur_order == 0` when `ap2m` already has a non-leaf L2 table, so it does not overwrite sub-pages. Clean.
    - Checked `nestedhap_fix_p2m` (`xen/arch/x86/mm/hap/nested_hap.c:72-101`): propagates on L2 fault and calls `domain_crash` on `p2m_set_entry` failure; does not skip superpage unmaps by probing one 4K entry. Clean for this defect.

- **Optional features/modes/parameters and Qubes defaults**:
  - `altp2m=1` boot parameter and per-domain altp2m mode/count: disabled under Qubes defaults (`hvm.c:108-109`, `libxl_types.idl:578-583,762-763`, `libxl_create.c:454-458`; absent from `qubes-core-admin`, `qubes-vmm-xen`, `qubes-core-libvirt`); guest cannot enable.

- **Ratings**:
  - `defect: high` — Leaves stale altp2m EPT mappings to unmapped/reclaimed/overwritten host MFNs on superpage propagation and on non-`INVALID_MFN` overwrites of remapped GFNs.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because `altp2m` is disabled.

---

## LEAD X44-0116-05 | xen/arch/x86/mm/altp2m.c:225 | p2m_switch_vcpu_altp2m_by_id checks altp2m_eptp instead of altp2m_visible_eptp (and omits array_index_nospec), letting emulated VMFUNC switch to hidden altp2m views

- **Consequences**:
  - (`shown`) **Hidden altp2m view visibility bypass via emulated `VMFUNC`**: an introspection agent or stubdom can hide an altp2m view from the guest via `HVMOP_altp2m_set_visibility(..., visible=0)` (`altp2m.c:783`), which sets `d->arch.altp2m_visible_eptp[idx] = INVALID_MFN` (removing it from the VMCS EPTP-list page used by hardware `VMFUNC`) while keeping `d->arch.altp2m_eptp[idx]` valid. However, on hosts without hardware `VMFUNC` (`!cpu_has_vmx_vmfunc`), `vmx_vcpu_emulate_vmfunc()` calls `p2m_switch_vcpu_altp2m_by_id(curr, regs->ecx)`, which checks `d->arch.altp2m_eptp[idx]` (`altp2m.c:225`) instead of `d->arch.altp2m_visible_eptp[idx]` (compare `p2m_switch_domain_altp2m_by_id` at `altp2m.c:505`), permitting the untrusted guest to switch directly into hidden altp2m views.
  - (`shown`) **Missing `array_index_nospec()` on guest-controlled `idx`**: `p2m_switch_vcpu_altp2m_by_id()` checks `if ( idx >= d->nr_altp2m )` (`altp2m.c:220`) and indexes `d->arch.altp2m_eptp[idx]` (`altp2m.c:225`) without `array_index_nospec()` (mitigated partially because `altp2m_list_lock(d)` at `:223` executes a spinlock/barrier before `:225`, though inconsistent with `altp2m_is_eptp_valid()` and all other `altp2m.c` indexing sites).

- **Path from the attacker to the line**:
  1. An HVM guest executes the `VMFUNC` instruction (`0f 01 d4`) with `EAX = 0` and `ECX = <hidden_view_idx>` on an Intel CPU without hardware VMFUNC (`!cpu_has_vmx_vmfunc`).
  2. VM exit -> `x86_emulate()` -> `x86emul_0f01()` -> `hvmemul_vmfunc()` (`xen/arch/x86/hvm/emulate.c:2686`) -> `vmx_vcpu_emulate_vmfunc()` (`xen/arch/x86/hvm/vmx/vmx.c:2516-2527`).
  3. `vmx_vcpu_emulate_vmfunc()` checks `!cpu_has_vmx_vmfunc && altp2m_active(curr->domain) && regs->eax == 0` and calls `p2m_switch_vcpu_altp2m_by_id(curr, regs->ecx)` (`xen/arch/x86/mm/altp2m.c:215-234`).
  4. Line `225` checks `d->arch.altp2m_eptp[idx] != mfn_x(INVALID_MFN)` instead of `altp2m_visible_eptp[idx]` and switches the vCPU to the hidden view.

- **What the attacker controls and what goes wrong**:
  - The untrusted HVM guest directly controls `regs->ecx` (`idx`) when executing `VMFUNC`. Because `p2m_switch_vcpu_altp2m_by_id()` is shared between privileged `p2m_altp2m_check()` (vm_event) and unprivileged `vmx_vcpu_emulate_vmfunc()` (guest instruction), it does not enforce `altp2m_visible_eptp[idx]` for guest-initiated switches.
  - Quoted code (`xen/arch/x86/mm/altp2m.c:215-234`):
    ```c
    bool p2m_switch_vcpu_altp2m_by_id(struct vcpu *v, unsigned int idx)
    {
        struct domain *d = v->domain;
        bool rc = false;

        if ( idx >= d->nr_altp2m )
            return rc;

        altp2m_list_lock(d);

        if ( d->arch.altp2m_eptp[idx] != mfn_x(INVALID_MFN) )
        {
            if ( p2m_set_altp2m(v, idx) )
                altp2m_vcpu_update_p2m(v);
            rc = 1;
        }

        altp2m_list_unlock(d);
        return rc;
    }
    ```
  - Quoted caller (`xen/arch/x86/hvm/vmx/vmx.c:2516-2527`):
    ```c
    static int cf_check vmx_vcpu_emulate_vmfunc(const struct cpu_user_regs *regs)
    {
        int rc = X86EMUL_EXCEPTION;
        struct vcpu *curr = current;

        if ( !cpu_has_vmx_vmfunc && altp2m_active(curr->domain) &&
             regs->eax == 0 &&
             p2m_switch_vcpu_altp2m_by_id(curr, regs->ecx) )
            rc = X86EMUL_OKAY;

        return rc;
    }
    ```

- **Preconditions under Qubes defaults**:
  - Requires `altp2m=1` boot parameter and per-domain altp2m active (disabled under Qubes defaults), plus an Intel VMX host without hardware VMFUNC (`!cpu_has_vmx_vmfunc`, e.g., pre-Haswell or nested VMX without VMFUNC exposed).
  - No hypercall privilege is needed beyond running inside the HVM guest itself (even in `XEN_ALTP2M_external` or `XEN_ALTP2M_limited` mode where the guest cannot call `HVMOP_altp2m_switch_p2m`).

- **Decisive observation for a lab test**:
  - On an altp2m-enabled HVM domain on a CPU/nested-VMX setup with `!cpu_has_vmx_vmfunc`, create altp2m view `1`, hide it via `HVMOP_altp2m_set_visibility(altp2m_idx=1, visible=0)`, then execute `VMFUNC` (`EAX=0, ECX=1`) inside the guest; observe that instead of injecting `#UD` (as hardware VMFUNC would for an `INVALID_MFN` EPTP-list slot), `vmx_vcpu_emulate_vmfunc` returns `X86EMUL_OKAY` and switches the vCPU to hidden view `1`.

- **Duplicate search**:
  - Upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 215,234:xen/arch/x86/mm/altp2m.c` confirms line `225` still checks `d->arch.altp2m_eptp[idx]`. Not fixed upstream.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/mm/altp2m.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `XF44-0059/LEDGER.tsv` and `XF44-0032/LEDGER.tsv` marked `vmx_vcpu_emulate_vmfunc` and `hvmemul_vmfunc` clean under Qubes defaults without checking `altp2m_eptp` vs `altp2m_visible_eptp` inside `p2m_switch_vcpu_altp2m_by_id`. No prior finding covers this visibility bypass.

- **Comparison with `r43`**:
  - Identical defect in `r43` at `xen/arch/x86/mm/altp2m.c:208` (inside `p2m_switch_vcpu_altp2m_by_id`, `r43:198-217`; only the upper bound changed from `MAX_ALTP2M` to `d->nr_altp2m`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/altp2m.c:p2m_switch_vcpu_altp2m_by_id -k 10` and `xenidx.py query --tree r44 "switch altp2m view by index checking altp2m_eptp instead of altp2m_visible_eptp" -k 8`:
    - Checked `p2m_switch_domain_altp2m_by_id` (`altp2m.c:490-519`): correctly checks `d->arch.altp2m_visible_eptp[idx]` at `:505` (though it also omits `array_index_nospec` after `altp2m_list_lock`).
    - Checked `p2m_altp2m_check` (`altp2m.c:209-213`): privileged vm_event caller of `p2m_switch_vcpu_altp2m_by_id` (intended to be able to switch to hidden views; the bug is sharing the visibility-unchecked function with guest-initiated `vmx_vcpu_emulate_vmfunc`).
    - Checked `p2m_find_altp2m_by_eptp` (`p2m-ept.c:1592-1617`): internal EPTP-to-index reverse lookup, not a guest index switch. Clean.

- **Optional features/modes/parameters and Qubes defaults**:
  - `altp2m=1` boot parameter and per-domain altp2m mode/count: disabled under Qubes defaults (`hvm.c:108-109`, `libxl_types.idl:578-583,762-763`, `libxl_create.c:454-458`; absent from `qubes-core-admin`, `qubes-vmm-xen`, `qubes-core-libvirt`); guest cannot enable.
  - `!cpu_has_vmx_vmfunc`: hardware-dependent (modern Intel Haswell+ CPUs support VMFUNC; older Intel CPUs or nested VMX without VMFUNC do not). Guest cannot change host `cpu_has_vmx_vmfunc`.

- **Ratings**:
  - `defect: medium` — Clear security-boundary inconsistency where emulated `VMFUNC` bypasses `HVMOP_altp2m_set_visibility` hiding enforced by hardware `VMFUNC` and `p2m_switch_domain_altp2m_by_id`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`altp2m` disabled) and further requires `!cpu_has_vmx_vmfunc`.

---

## LEAD X44-0116-06 | xen/arch/x86/mm/altp2m.c:558 | p2m_change_altp2m_gfn ignores non-zero error return from ap2m->set_entry and silently returns 0

- **Consequences**:
  - (`shown`) **Silent failure returned as success (`rc = 0`)**: at `altp2m.c:553`, `rc` is overwritten with `0` upon success of `altp2m_get_effective_entry(ap2m, new_gfn, ...)`. At line `558`, `if ( !ap2m->set_entry(...) ) { rc = 0; ... }` has no `else` branch and never stores the return value of `ap2m->set_entry()` into `rc`. When `ap2m->set_entry()` fails (e.g., `-ENOMEM` when splitting a 2 MiB EPT superpage under HAP pool exhaustion, or `-EINVAL`), `p2m_change_altp2m_gfn()` leaves `min_remapped_gfn`/`max_remapped_gfn` un-updated and silently returns `0` to the caller while the requested GFN remapping did not happen (and `old_gfn` was already prepopulated at line `548`).

- **Path from the attacker to the line**:
  1. An authorized caller (stubdom in `external`/`limited`/`mixed`, or guest in `mixed`) invokes `__HYPERVISOR_hvm_op(HVMOP_altp2m)` with `a.cmd = HVMOP_altp2m_change_gfn` and valid `old_gfn`, `new_gfn != INVALID_GFN`.
  2. `do_hvm_op()` (`hvm.c:5175`) -> `do_altp2m_op()` (`hvm.c:4867-4874`) -> `p2m_change_altp2m_gfn()` (`xen/arch/x86/mm/altp2m.c:521-573`).
  3. Lines `548` and `553` both return `0`, setting `rc = 0`.
  4. Line `558` calls `ap2m->set_entry(...)`, which returns a negative error code (e.g., `-ENOMEM`); the `if` body is skipped, and line `572` returns the stale `rc == 0`.

- **What the attacker controls and what goes wrong**:
  - The caller supplies `view`, `old_gfn`, and `new_gfn` (e.g., when HAP paging memory is depleted so splitting a superpage in `ap2m->set_entry` returns `-ENOMEM`).
  - Quoted code (`xen/arch/x86/mm/altp2m.c:548-573`):
    ```c
        rc = altp2m_get_effective_entry(ap2m, old_gfn, &mfn, &t, &a,
                                        AP2MGET_prepopulate);
        if ( rc )
            goto out;

        rc = altp2m_get_effective_entry(ap2m, new_gfn, &mfn, &t, &a,
                                        AP2MGET_query);
        if ( rc )
            goto out;

        if ( !ap2m->set_entry(ap2m, old_gfn, mfn, PAGE_ORDER_4K, t, a,
                              (current->domain != d)) )
        {
            rc = 0;

            if ( gfn_x(new_gfn) < ap2m->min_remapped_gfn )
                ap2m->min_remapped_gfn = gfn_x(new_gfn);
            if ( gfn_x(new_gfn) > ap2m->max_remapped_gfn )
                ap2m->max_remapped_gfn = gfn_x(new_gfn);
        }

     out:
        p2m_unlock(ap2m);
        p2m_unlock(hp2m);
        return rc;
    }
    ```

- **Preconditions under Qubes defaults**:
  - Requires `altp2m=1` boot parameter and per-domain altp2m configured (disabled under Qubes defaults), plus an error return from `ap2m->set_entry()` (e.g., HAP pool OOM during EPT superpage split).

- **Decisive observation for a lab test**:
  - On an altp2m-enabled HVM domain whose HAP paging pool is exhausted (so splitting a prepopulated 2 MiB entry in `ap2m` fails with `-ENOMEM` in `ept_set_entry`), invoke `HVMOP_altp2m_change_gfn` on an `old_gfn` inside that 2 MiB superpage; observe the hypercall returning `0` instead of `-ENOMEM` while `old_gfn` in `ap2m` still maps its original MFN.

- **Duplicate search**:
  - Upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 521,573:xen/arch/x86/mm/altp2m.c` confirms lines `558-567` are unchanged since `ae7584f636`. Not fixed upstream.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/mm/altp2m.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no hit for `p2m_change_altp2m_gfn`.

- **Comparison with `r43`**:
  - Identical defect in `r43` at `xen/arch/x86/mm/altp2m.c:543` (inside `p2m_change_altp2m_gfn`, `r43:504-558`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/altp2m.c:p2m_change_altp2m_gfn -k 10` and `xenidx.py query --tree r44 "p2m set_entry return value ignored or overwritten with zero on error" -k 8`:
    - Checked `p2m_set_altp2m_mem_access` (`mem_access.c:272`), `p2m_set_entry` (`p2m.c:422-453`), `set_typed_p2m_entry` (`p2m.c:1107`), `p2m_set_suppress_ve_multi` (`altp2m.c:704`): all capture and propagate/record the return code of `set_entry`. `p2m_change_altp2m_gfn:558` is unique in leaving `rc == 0` when `ap2m->set_entry()` fails.

- **Optional features/modes/parameters and Qubes defaults**:
  - `altp2m=1` boot parameter and per-domain altp2m mode/count: disabled under Qubes defaults (`hvm.c:108-109`, `libxl_types.idl:578-583,762-763`, `libxl_create.c:454-458`; absent from `qubes-core-admin`, `qubes-vmm-xen`, `qubes-core-libvirt`); guest cannot enable.

- **Ratings**:
  - `defect: low` — Clear error-handling bug (dead `rc = 0;` assignment with missing error capture) that reports failed remappings as success, with functional/introspection-integrity impact rather than host memory corruption.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because `altp2m` is disabled.

---

## LEAD X44-0116-07 | xen/arch/x86/mm/altp2m.c:177 | altp2m_get_effective_entry skips mfn_valid check on host_p2m (view 0) and skips p2m_ram_rw check on pre-populated altp2m entries

- **Consequences**:
  - (`shown`) **Unmapped holes treated as valid on `host_p2m` (`view == 0`), allocating EPT tables and inflating `host_p2m->max_mapped_pfn` to `(1ULL << 36) - 1`**: in `altp2m_get_effective_entry()`, the `if ( !mfn_valid(*mfn) || *t != p2m_ram_rw ) return -ESRCH;` check (`altp2m.c:187`) is nested inside `if ( !mfn_valid(*mfn) && !p2m_is_hostp2m(ap2m) )` (`altp2m.c:177`). When `p2m_set_suppress_ve_multi()` is called with `sve->view == 0`, it passes `p2m = host_p2m` (`altp2m.c:670,696`). For any unmapped GFN `start < (1ULL << 36)`, `ept_get_entry()` returns `*mfn = INVALID_MFN`, `*t = p2m_mmio_dm`, `*a = p2m_access_n` (`p2m-ept.c:1023-1024`), `altp2m_get_effective_entry()` skips the `if` because `p2m_is_hostp2m(host_p2m)` is true, and returns `0`. `p2m_set_suppress_ve_multi()` then calls `host_p2m->set_entry(host_p2m, _gfn(start), INVALID_MFN, PAGE_ORDER_4K, p2m_mmio_dm, p2m_access_n, sve->suppress_ve)` (`altp2m.c:704`), which allocates EPT intermediate paging pages for the unmapped GFN (`p2m-ept.c:843`), writes a non-present leaf with `suppress_ve`, and — because `p2mt == p2m_mmio_dm != p2m_invalid` — updates `host_p2m->max_mapped_pfn = start` (`p2m-ept.c:963-966`). A single `HVMOP_altp2m_set_suppress_ve(view=0, gfn=(1ULL<<36)-1)` call inflates `host_p2m->max_mapped_pfn` to `0xfffffffff` (256 TiB, corrupting `XENMEM_maximum_gpfn` and extending loops bounded by `max_mapped_pfn` in `relinquish_p2m_mapping`, `p2m_log_dirty_range`, and `ept_dump_p2m_table`), and calling `set_suppress_ve_multi` over an unmapped range exhausts the domain's HAP pool (compare `p2m_get_suppress_ve` at `altp2m.c:759`, which explicitly returns `-ESRCH` when `!mfn_valid(mfn)` on `host_p2m`).
  - (`shown`) **Bypass of `*t != p2m_ram_rw` filter on pre-populated `ap2m` entries**: if a non-`p2m_ram_rw` GFN (e.g., `p2m_mmio_direct`, `p2m_grant_map_rw`, `p2m_ram_ro`) has already been propagated into `ap2m` (via `p2m_altp2m_get_or_propagate`), `mfn_valid(*mfn)` is already true at `altp2m.c:174`, so `altp2m_get_effective_entry()` skips `*t != p2m_ram_rw` and returns `0` with that non-RAM type, letting `p2m_change_altp2m_gfn()` alias `p2m_mmio_direct` / `p2m_grant_map_rw` / `p2m_ram_ro` entries onto another GFN in `ap2m`.

- **Path from the attacker to the line**:
  1. An authorized caller (stubdom in `external`/`limited`/`mixed`, or guest in `mixed`) invokes `__HYPERVISOR_hvm_op(HVMOP_altp2m)` with `a.cmd = HVMOP_altp2m_set_suppress_ve` (or `HVMOP_altp2m_set_suppress_ve_multi`) with `view = 0` and an unmapped `gfn` (e.g., `(1ULL << 36) - 1`).
  2. `do_hvm_op()` (`hvm.c:5175`) -> `do_altp2m_op()` (`hvm.c:4742-4772`) -> `p2m_set_suppress_ve_multi()` (`altp2m.c:666-707`, passing `p2m = host_p2m`) -> `altp2m_get_effective_entry()` (`altp2m.c:170-207`).
  3. Line `177` sees `p2m_is_hostp2m(ap2m) == true`, returns `0` with `mfn = INVALID_MFN, t = p2m_mmio_dm`, and line `704` invokes `ept_set_entry()` (`p2m-ept.c:843,951,963-966`).
  4. For the second consequence, `HVMOP_altp2m_change_gfn` (`hvm.c:4871`) -> `p2m_change_altp2m_gfn()` (`altp2m.c:553`) -> `altp2m_get_effective_entry()` (`altp2m.c:174-177`) skips `*t != p2m_ram_rw` whenever `new_gfn` is already mapped in `ap2m`.

- **What the attacker controls and what goes wrong**:
  - The caller controls `view = 0` and any unmapped `gfn < (1ULL << 36)` (or a `new_gfn` already populated in `ap2m` with a non-`p2m_ram_rw` type).
  - Quoted code (`xen/arch/x86/mm/altp2m.c:170-191`):
    ```c
    int altp2m_get_effective_entry(struct p2m_domain *ap2m, gfn_t gfn, mfn_t *mfn,
                                   p2m_type_t *t, p2m_access_t *a,
                                   bool prepopulate)
    {
        *mfn = ap2m->get_entry(ap2m, gfn, t, a, 0, NULL, NULL);

        /* Check host p2m if no valid entry in alternate */
        if ( !mfn_valid(*mfn) && !p2m_is_hostp2m(ap2m) )
        {
            struct p2m_domain *hp2m = p2m_get_hostp2m(ap2m->domain);
            unsigned int page_order;
            int rc;

            *mfn = p2m_get_gfn_type_access(hp2m, gfn, t, a, P2M_ALLOC | P2M_UNSHARE,
                                           &page_order, 0);

            rc = -ESRCH;
            if ( !mfn_valid(*mfn) || *t != p2m_ram_rw )
                return rc;
    ```
  - Quoted `ept_set_entry` (`xen/arch/x86/mm/p2m-ept.c:963-966`):
    ```c
            if ( p2mt != p2m_invalid &&
                 (gfn + (1UL << order) - 1 > p2m->max_mapped_pfn) )
                /* Track the highest gfn for which we have ever had a valid mapping */
                p2m->max_mapped_pfn = gfn + (1UL << order) - 1;
    ```

- **Preconditions under Qubes defaults**:
  - Requires `altp2m=1` boot parameter and per-domain altp2m configured (disabled under Qubes defaults).

- **Decisive observation for a lab test**:
  - On an altp2m-enabled HVM domain, invoke `HVMOP_altp2m_set_suppress_ve(view=0, gfn=0xfffffffff, suppress_ve=1)` on an unmapped GFN and observe that it returns `0` (whereas `HVMOP_altp2m_get_suppress_ve(view=0, gfn=0xfffffffff)` returns `-ESRCH`) and that `XENMEM_maximum_gpfn` (`host_p2m->max_mapped_pfn`) jumps to `0xfffffffff`.

- **Duplicate search**:
  - Upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -n 5 --oneline -- xen/arch/x86/mm/altp2m.c` shows commit `38a5bfc7f2` (Jan 2026) added `*a = ap2m->default_access;` in `altp2m_get_effective_entry()` but did not fix the missing `mfn_valid()` check for `p2m_is_hostp2m(ap2m)` or the `*t != p2m_ram_rw` bypass on pre-populated `ap2m` entries.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/mm/altp2m.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior finding covers this defect in `altp2m_get_effective_entry()`.

- **Comparison with `r43`**:
  - Identical defect in `r43` at `xen/arch/x86/mm/altp2m.c:163` (inside `altp2m_get_effective_entry`, `r43:156-190`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/altp2m.c:altp2m_get_effective_entry -k 10` and `xenidx.py query --tree r44 "get_entry returns INVALID_MFN on host p2m without checking mfn_valid before calling set_entry" -k 8`:
    - Checked `p2m_get_suppress_ve` (`altp2m.c:759`): explicitly checks `if ( !mfn_valid(mfn) ) rc = -ESRCH;` for both `host_p2m` and `ap2m`. Clean.
    - Checked `set_mem_access` (`xen/arch/x86/mm/mem_access.c:281-296`, outside this chunk): when `ap2m == NULL` (`altp2m_idx == 0`), calls `p2m_get_gfn_type_access` and passes `mfn`/`t` directly to `p2m->set_entry` without checking `mfn_valid(mfn)` — a similar `host_p2m` unmapped-GFN pattern in `mem_access.c:292-295` (outside X44-0116).

- **Optional features/modes/parameters and Qubes defaults**:
  - `altp2m=1` boot parameter and per-domain altp2m mode/count: disabled under Qubes defaults (`hvm.c:108-109`, `libxl_types.idl:578-583,762-763`, `libxl_create.c:454-458`; absent from `qubes-core-admin`, `qubes-vmm-xen`, `qubes-core-libvirt`); guest cannot enable.

- **Ratings**:
  - `defect: medium` — Skips `mfn_valid()` on `host_p2m` (allowing EPT page-table allocation on unmapped holes and inflation of `host_p2m->max_mapped_pfn` to 256 TiB) and skips `*t != p2m_ram_rw` on pre-populated altp2m entries.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because `altp2m` is disabled.

---

## LEAD X44-0116-08 | xen/arch/x86/mm/guest_walk.c:225 | guest_walk_tables in 3-level PAE mode indexes top_map with 9-bit l3_table_offset (0..511) instead of 2-bit PAE mask (0..3), causing OOB host read past top_mfn when va >= 4 GiB

- **Consequences**:
  - (`shown`) **Out-of-bounds 8-byte Xen read past the mapped guest CR3 page (`top_mfn`) into `mfn_to_virt(top_mfn + 1)`**: in 3-level PAE mode (`guest_walk_3.c`, `GUEST_PAGING_LEVELS == 3`), the PAE PDPT has only 4 entries (32 bytes), and `hap_p2m_ga_to_gfn_3_levels()` (`hap/guest_walk.c:76-79`) adds `cr3 & ~(PAGE_MASK | 31)` (up to `0xfe0`) to `top_map = map_domain_page(top_mfn)`. However, `guest_walk_tables_3_levels()` (`guest_walk.c:222,225`) indexes `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]`, where `guest_l3_table_offset(a)` expands to 9-bit `l3_table_offset(a)` = `((a) >> 30) & 511` (`xen/arch/x86/include/asm/guest_pt.h:174`, `xen/arch/x86/include/asm/page.h:198-199`) rather than `GUEST_L3_PAGETABLE_ENTRIES - 1` (`3`). Whenever `va >= 0x100000000UL` (`(va >> 30) & 511 >= 4`), `guest_walk.c:225` reads 8 bytes out of bounds past the 32-byte PDPT — and when `(cr3 & 0xfe0) + index * 8 >= 0x1000`, past the end of `top_mfn` into adjacent physical frame `top_mfn + 1` (up to offset `+0x1fd8` bytes from `mfn_to_virt(top_mfn)`).
  - (`shown`) **Hypervisor crash (fatal supervisor `#PF`)**: if `top_mfn + 1` is not mapped in Xen's direct map (e.g., end of a RAM bank / MMIO hole), dereferencing `((guest_l3e_t *)top_map)[index]` crashes the Xen host.
  - (`inferred`) **Cross-domain / Xen memory information leak oracle**: if `top_mfn + 1` belongs to Xen or another domain, the 8 out-of-bounds bytes are parsed as a guest PAE PDPTE (revealing whether `_PAGE_PRESENT` and reserved bits match, and if valid, walking the guest GFN encoded in those bytes and storing the 8 bytes in the per-vCPU `hvmemul_write_cache` keyed by `l3gpa`).

- **Path from the attacker to the line**:
  1. Any unprivileged HVM or PVH qube under Qubes OS defaults switches a vCPU into 32-bit PAE protected mode (`CR0.PG = 1`, `CR4.PAE = 1`, `EFER.LMA = 0`) with `CR3` aligned near the end of its page (`cr3 & 0xfe0 == 0xfe0`).
  2. The guest invokes a 32-bit compat hypercall whose handle translation widens a 32-bit pointer without a 4 GiB range check — specifically `SCHEDOP_poll` (`compat_sched_op` -> `compat_poll()`, `xen/common/sched/compat.c:24-34`, documented as co-cause in `XF44-0020-01`) with `compat->ports` near `0xfffffffc` and `nr_ports >= 2` (so `ports + idx * sizeof(evtchn_port_t)` crosses `0x100000000UL`).
  3. `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:175`) -> `compat_sched_op()` -> `compat_poll()` (`compat.c:29,33`) -> `do_poll()` (`core.c:1493`, where `guest_handle_okay()` short-circuits to `true` because `paging_mode_external(d)`) -> `__copy_from_guest_offset()` -> `copy_from_user_hvm()` -> `__hvm_copy()` (`xen/arch/x86/hvm/hvm.c:3359`, performing 64-bit address arithmetic with no 32-bit wrap) -> `hvm_translate_get_page()` -> `paging_gva_to_gfn()` (`hvm.c:3258`).
  4. `paging_gva_to_gfn()` dispatches to `hap_gva_to_gfn_3_levels()` -> `hap_p2m_ga_to_gfn_3_levels()` (`xen/arch/x86/mm/hap/guest_walk.c:76-81`), which sets `top_map = map_domain_page(top_mfn) + (cr3 & ~(PAGE_MASK | 31))` and calls `guest_walk_tables_3_levels()` (`xen/arch/x86/mm/guest_walk.c:220-227`).
  5. At `guest_walk.c:225`, `guest_l3_table_offset(va)` evaluates to `4` (for `va = 0x100000000UL`), reading 8 bytes at `mfn_to_virt(top_mfn) + 0x1000` (`top_mfn + 1`).

- **What the attacker controls and what goes wrong**:
  - Any HVM or PVH guest kernel controls its paging mode (32-bit PAE), `CR3` (including low bits `cr3 & 0xfe0` up to `0xfe0`), and the linear address `va >= 0x100000000UL` passed via `compat_poll` (or any other caller passing `va >= 4 GiB` to `guest_walk_tables_3_levels`).
  - Quoted code (`xen/arch/x86/mm/guest_walk.c:219-227`, compiled via `guest_walk_3.c` with `GUEST_PAGING_LEVELS == 3`):
    ```c
    #else /* PAE only... */

        /* Get the l3e and check its flag */
        l3gpa = gfn_to_gaddr(top_gfn) + ((unsigned long)top_map & ~PAGE_MASK) +
                guest_l3_table_offset(va) * sizeof(gw->l3e);
        if ( !hvmemul_read_cache(v, l3gpa, &gw->l3e, sizeof(gw->l3e)) )
        {
            gw->l3e = ((guest_l3e_t *)top_map)[guest_l3_table_offset(va)];
            hvmemul_write_cache(v, l3gpa, &gw->l3e, sizeof(gw->l3e));
        }
    ```
  - Quoted macro (`xen/arch/x86/include/asm/guest_pt.h:90,174` and `xen/arch/x86/include/asm/page.h:198-199`):
    ```c
    #define GUEST_L3_PAGETABLE_ENTRIES        4
    ...
    #define guest_l3_table_offset(a) l3_table_offset(a)
    ```
    ```c
    #define l3_table_offset(a)         \
        (((a) >> L3_PAGETABLE_SHIFT) & (L3_PAGETABLE_ENTRIES - 1))
    ```
  - Quoted caller (`xen/arch/x86/mm/hap/guest_walk.c:76-81`):
    ```c
        top_map = map_domain_page(top_mfn);
    #if GUEST_PAGING_LEVELS == 3
        top_map += (cr3 & ~(PAGE_MASK | 31));
    #endif
        walk_ok = guest_walk_tables(v, p2m, ga, &gw, *pfec,
                                    top_gfn, top_mfn, top_map);
    ```

- **Preconditions under Qubes defaults**:
  - **None beyond running an ordinary HVM or PVH qube**: AppVMs in Qubes OS are PVH by default, and sys-net/sys-usb/standalone HVMs are HVM by default; both run with `CONFIG_HVM=y` and HAP enabled (`paging_mode_external(d) == true`).
  - Does **not** require `CONFIG_PV32` (32-bit compat hypercalls on HVM/PVH are always active when `CONFIG_HVM=y`).
  - XSM is disabled, and `SCHEDOP_poll` is an ordinary unprivileged guest hypercall.

- **Decisive observation for a lab test**:
  - In a stock Qubes OS PVH or HVM qube switched to 32-bit PAE mode with `CR3` at offset `0xfe0` of a guest page, invoke 32-bit `SCHEDOP_poll` with `ports = 0xfffffffc` and `nr_ports = 2`; observe `guest_walk_tables_3_levels()` (`guest_walk.c:225`) computing `guest_l3_table_offset(0x100000000) == 4` and reading 8 bytes at `mfn_to_virt(top_mfn) + 0x1000` (triggering a fatal Xen `#PF` when `top_mfn + 1` is unmapped in the direct map, or parsing adjacent frame contents as a PDPTE when mapped).

- **Duplicate search**:
  - Upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 220,235:xen/arch/x86/mm/guest_walk.c` shows line `225` was last modified by `8e85181cf8` (*"x86/mm: use cache in guest_walk_tables()"*); commits `0345b835dc` and `578ac3ee3e` (Aug-Sep 2026) added `ACCESS_ONCE()` to lines 132/167/267/356 but did not touch line `225` or `guest_l3_table_offset`. Not fixed upstream.
  - `xsa-history.tsv`: lists `XSA-173` and `XSA-176` for `xen/arch/x86/mm/guest_walk.c`; neither changed `guest_l3_table_offset` to mask with `GUEST_L3_PAGETABLE_ENTRIES - 1`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **co-cause of `XF44-0020` (`LEAD X44-0020-01`)**, which reported the caller-side missing 4 GiB bound check in `compat_poll()` (`xen/common/sched/compat.c:29`) triggering this exact OOB read at `xen/arch/x86/mm/guest_walk.c:225`. Recorded here because `guest_walk.c:225` is the sink/bounds-violation site in chunk X44-0116 (fixing `guest_walk_tables` / `guest_l3_table_offset` directly prevents any caller passing `va >= 4 GiB` in PAE mode from reading past the 4-entry PDPT, independently of individual compat hypercall fixes).

- **Comparison with `r43`**:
  - Identical defect in `r43` at `xen/arch/x86/mm/guest_walk.c:225` (`xen/arch/x86/include/asm/guest_pt.h:180` identically defines `#define guest_l3_table_offset(a) l3_table_offset(a)`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/guest_walk.c:guest_walk_tables -k 10` and `xenidx.py query --tree r44 "3-level PAE guest page walk indexing top_map PDPT with l3_table_offset exceeding 4 entries" -k 8`:
    - Checked `guest_walk_tables` 2-level (`guest_walk_2.c`, L2 masked to `0..1023`, 4096 bytes) and 4-level (`guest_walk_4.c`, L4/L3/L2/L1 masked to `0..511`, 4096 bytes): both stay within the mapped 4 KiB page. Clean.
    - Checked `nept_walk_tables` / `ept_lvl_table_offset` (`xen/arch/x86/mm/hap/nested_ept.c:132-208`): always 4-level 512-entry EPT pages (`& 511` stays within 4 KiB). Clean.
    - Checked `do_page_walk` (`xen/arch/x86/x86_64/mm.c:62-112`): PV 64-bit 4-level only (`is_pv_vcpu(v)` + `is_canonical_address(addr)`). Clean.
    - Note that in addition to `compat_poll`, any other 32-bit compat hypercall widening a handle via `guest_from_compat_handle` without a 4 GiB check (multiple sites listed in `xen/common/compat/`, `xen/arch/x86/hvm/dm.c:681`, `xen/arch/x86/hvm/hvm.c:4981-4983`, outside X44-0116) shares the same sink at `guest_walk.c:225`.

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_HVM=y` and HAP: enabled by default in Qubes `xen/.config` for all PVH AppVMs and HVM qubes (`qubes-vmm-xen`, `qubes-core-admin`).
  - Guest 32-bit PAE mode (`CR0.PG=1, CR4.PAE=1, EFER.LMA=0`): controlled entirely by the guest kernel inside any HVM or PVH qube.

- **Ratings**:
  - `defect: high` — Deterministic architectural out-of-bounds host read past `top_mfn` into `mfn_to_virt(top_mfn + 1)` (fatal host `#PF` or host/cross-domain memory read as PDPTE), directly in `guest_walk_tables_3_levels()` (`guest_walk.c:225` + `guest_pt.h:174`).
  - `trigger under Qubes defaults: high` — Reachable under stock Qubes OS defaults from any unprivileged PVH or HVM qube with no optional Xen boot parameters, no XSM changes, and no special device configuration (via `compat_poll`, co-cause of `XF44-0020-01`).
