# Findings — X43-0043 (`xen/arch/x86/mm/p2m-pt.c:1-1187`, tree `r43`)

## LEAD X43-0043-01 | xen/arch/x86/mm/p2m-pt.c:812 | Unlocked p2m_pt_get_entry() double-reads PTEs and walks freed P2M tables without RCU or locks

- **Attacker-to-line call chain:**
  - **Path A (HVM/PVH qube or PV stubdom via `HVMOP_get_mem_type`):**
    1. `do_hvm_op()` -> `HVMOP_get_mem_type` (`xen/arch/x86/hvm/hvm.c:5121`) -> `hvmop_get_mem_type()` (`xen/arch/x86/hvm/hvm.c:5033-5061`).
    2. `rcu_lock_domain_by_any_id(a.domid)` (`hvm.c:5044`) + `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type)` (`hvm.c:5048`, passes for an HVM/PVH qube on `DOMID_SELF` or a PV stubdom on its target HVM qube).
    3. `get_gfn_query_unlocked(d, a.pfn, &t)` (`hvm.c:5061`, defined at `xen/arch/x86/include/asm/p2m.h:536-542`) -> `_get_gfn_type_access(..., locked = 0)` (`asm/p2m.h:476`) -> `p2m_get_gfn_type_access(..., locked = false)` (`xen/arch/x86/mm/p2m.c:280-293`, `gfn_lock_if(false, ...)` acquires no lock) -> `p2m->get_entry()` = `p2m_pt_get_entry()` (`xen/arch/x86/mm/p2m-pt.c:769-935`).
  - **Path B (HVM/PVH qube via emulated string I/O / MMIO or MTRR/PAT lookup):**
    1. Guest vCPU triggers emulated I/O (`hvmemul_do_io_buffer()` at `xen/arch/x86/hvm/emulate.c:338`, `hvmemul_rep_ins()` at `emulate.c:1850`, `hvmemul_rep_outs()` at `emulate.c:1931`, `hvmemul_rep_movs()` at `emulate.c:2010-2011`, `hvmemul_rep_stos()` at `emulate.c:2151`) or `get_pat_flags()` (`xen/arch/x86/hvm/mtrr.c:348`) or fatal/traced NPF (`svm_do_nested_pgfault()` at `xen/arch/x86/hvm/svm/svm.c:1629,1654`).
    2. Calls `get_gfn_query_unlocked()` (or `p2m_get_gfn_type_access(..., locked = 0)`) -> `p2m_pt_get_entry()` (`p2m-pt.c:769-935`) with no P2M lock held.
  - **Concurrent mutator Path 1 (same HVM/PVH qube vCPU 2 or stubdom via `XENMEM_populate_physmap`):**
    1. `do_memory_op()` -> `XENMEM_populate_physmap` -> `populate_physmap()` (`xen/common/memory.c:158-296`) with `extent_order = 9` (`<= CONFIG_DOMU_MAX_ORDER = 9`).
    2. `guest_physmap_add_page()` (`xen/arch/x86/mm/physmap.c:53`) -> `p2m_add_page()` (`xen/arch/x86/mm/p2m.c:605-740`) -> `p2m_set_entry()` (`p2m.c:407-427`) -> `p2m_pt_set_entry()` (`p2m-pt.c:565-766`, `page_order = PAGE_ORDER_2M`).
    3. Overwrites the non-leaf L2 entry with a 2 MiB superpage (`write_p2m_entry()` at `p2m-pt.c:737`) and immediately frees the old L1 table (`p2m_free_entry()` at `p2m-pt.c:761` -> `p2m_free_ptp()` at `p2m.c:460-476` -> `hap_free_p2m_page()` at `hap/hap.c:297-322`).
  - **Concurrent mutator Path 2 (domain teardown during stubdom `HVMOP_get_mem_type`):**
    1. `domain_kill(d)` -> `domain_relinquish_resources(d)` -> `paging_teardown(d)` (`paging.c:800-806`) -> `hap_teardown(d)` (`hap/hap.c:569-620`) -> `p2m_teardown(hostp2m, false, preempted)` (`xen/arch/x86/mm/p2m-basic.c:148-194`).
    2. While `d` is still in `domlist` (`d->is_dying == DOMDYING_dying`), `p2m_teardown()` holds only `p2m_lock(p2m)` and frees every non-root L3/L2/L1 page via `hap_free_p2m_page()` -> `hap_free()` -> `free_domheap_page(pg)` (`hap/hap.c:260-265`) immediately with no RCU grace period.

- **What the attacker controls and what goes wrong:**
  - The attacker controls the queried `gfn` (`a.pfn` or emulated GPA), the timing of concurrent `HVMOP_get_mem_type` / emulated I/O lookups on one vCPU (or stubdom) against `XENMEM_populate_physmap(extent_order = 9)` on another vCPU (or domain teardown), and the contents of guest RAM pages mapped at 2 MiB order.
  - Quoted code (`xen/arch/x86/mm/p2m-pt.c:812-824, 831-866, 868-907, 911-934`):
    ```c
    /* L4: */
    if ( (l4e_get_flags(*l4e) & _PAGE_PRESENT) == 0 ) { ... }
    mfn = l4e_get_mfn(*l4e);
    recalc = needs_recalc(l4, *l4e);

    /* L3 (lines 832-865): */
    flags = l3e_get_flags(*l3e);
    if ( !(flags & _PAGE_PRESENT) ) { ... }
    if ( flags & _PAGE_PSE ) {
        mfn = mfn_add(l3e_get_mfn(*l3e), ...);
        ...
    }
    mfn = l3e_get_mfn(*l3e);
    ...
    /* L2 (lines 868-907): */
    l2e = map_domain_page(mfn);
    l2e += l2_table_offset(addr);
    ...
    flags = l2e_get_flags(*l2e);
    if ( !(flags & _PAGE_PRESENT) ) { ... }
    if ( flags & _PAGE_PSE ) {
        mfn = mfn_add(l2e_get_mfn(*l2e), l1_table_offset(addr));
        ...
    }
    mfn = l2e_get_mfn(*l2e);
    if ( needs_recalc(l2, *l2e) )
        recalc = 1;
    unmap_domain_page(l2e);

    l1e = map_domain_page(mfn);
    ```
  - Consequences:
    - `shown`: **Non-atomic double-reads of `*l4e`, `*l3e`, `*l2e`, `*l1e`:** When `p2m_pt_get_entry()` runs unlocked, line 874 reads `flags` from `*l2e` while it is a present non-PSE pointer to an L1 table. Before line 901 reads `mfn = l2e_get_mfn(*l2e)`, a concurrent `p2m_pt_set_entry(..., PAGE_ORDER_2M, ...)` can overwrite `*l2e` with a 2 MiB superpage whose MFN points to guest-controlled RAM (or clear it to `l2e_empty()`, MFN 0). Line 906 then passes that guest RAM MFN to `map_domain_page(mfn)` and parses attacker-controlled RAM bytes as an `l1_pgentry_t` (`p2m-pt.c:912-934`). The same double-read exists at `*l3e` (`p2m-pt.c:832` vs `862`) and `*l1e` (`p2m-pt.c:912` vs `929`).
    - `shown`: **Out-of-range `p2m_type_t` / shift UB:** `p2m_flags_to_type()` (`asm/p2m.h:833`) extracts 7 bits (`0..127`) from PTE bits 52..58. When `p2m_pt_get_entry()` reads attacker-controlled guest RAM as an L1 table, `l1t` can be `64..127`, producing undefined behavior in `p2m_to_mask(*t)` (`1UL << *t`) inside `p2m_is_valid(*t)` / `p2m_is_any_ram(*t)` (`p2m-pt.c:934`) and in `hvmop_get_mem_type()` (`hvm.c:5062-5068`), and in debug builds trips `ASSERT(mfn_valid(mfn) || !p2m_is_any_ram(*t) || p2m_is_paging(*t))` (`p2m-pt.c:933`), which is compiled out in release builds.
    - `shown`: **Use-after-free of freed P2M page tables:** Neither `p2m_teardown()` (`p2m-basic.c:179` -> `hap_free()` -> `free_domheap_page()` at `hap.c:262`) nor `p2m_free_entry()` (`p2m-pt.c:205` -> `p2m_free_ptp()` -> `hap_free_p2m_page()`) waits for an RCU grace period or excludes unlocked `p2m_pt_get_entry()` walkers. A concurrent `HVMOP_get_mem_type` from a stubdom during target domain teardown (while `rcu_lock_domain_by_any_id` still finds `d`) walks freed L3/L2/L1 pages via `map_domain_page(mfn)` (`p2m-pt.c:826,868,906`).
    - `inferred`: If a freed P2M table page during `p2m_teardown()` is reallocated and overwritten (for example by another domain or Xen heap) before `p2m_pt_get_entry()` dereferences `l3e`/`l2e`/`l1e`, an arbitrary 40-bit MFN extracted from the reallocated page is passed to `map_domain_page(mfn)` (`p2m-pt.c:868,906`), causing either a hypervisor `#PF` host crash (unmapped directmap address) or disclosure of arbitrary host physical memory bits (bits 52..58 mapped into `a.mem_type` in `hvmop_get_mem_type()`).

- **Preconditions under Qubes defaults:**
  - AMD x86_64 host (uses AMD SVM NPT and `p2m-pt.c`; Intel hosts hit the analogous `ept_get_entry()` variant).
  - Any HVM or PVH qube with >= 2 vCPUs (Qubes default `vcpus = 2`, `qubes-core-admin/qubes/vm/qubesvm.py:903`) for the `p2m_pt_set_entry` order-9 double-read race; or a compromised PV stubdom targeting an HVM qube undergoing teardown for the `p2m_teardown()` UAF.
  - `CONFIG_HVM=y`, `CONFIG_XSM=n` (dummy policy grants `XSM_TARGET` to `DOMID_SELF` and stubdom-to-target), `CONFIG_DOMU_MAX_ORDER=9` (default in `xen/arch/x86/include/asm/config.h`).
  - Not established: whether an HVM/PVH qube can reliably win the `p2m_teardown()` UAF without stubdom cooperation, and whether reallocation timing on a live AMD Qubes host reliably lands attacker-controlled contents in a freed L3/L2 page before `map_domain_page()`.

- **Decisive observation for a lab test:**
  - On an AMD Qubes 4.3 host (or debug/instrumented Xen build with `p2m-pt.c` active), run two threads inside a 2-vCPU HVM/PVH guest where one thread loops `HVMOP_get_mem_type` on a GFN inside a 2 MiB-aligned range backed by a 4 KiB L1 table while the second thread loops `XENMEM_populate_physmap(extent_order = 9)` replacing that L2 entry with a 2 MiB guest RAM block filled with crafted non-zero PTE bit patterns (e.g., `p2m_ram_ro` type bits `3 << 52` + `_PAGE_PRESENT`) and re-splitting it. Observe `HVMOP_get_mem_type` returning `HVMMEM_ram_ro` (from guest RAM parsed as an L1 table) even though no page in that range was ever marked read-only, or observe the `ASSERT` at `p2m-pt.c:933` firing on a debug build. For the teardown UAF, observe `HVMOP_get_mem_type` from a stubdom on a dying target HVM domain dereferencing a page already returned to `free_domheap_page()` (detectable via page poisoning/KASAN or Xen `#PF`).

- **Duplicate search:**
  - Upstream `git log -L 805,935:xen/arch/x86/mm/p2m-pt.c` on `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`, 4.23-unstable): latest commit touching `p2m_pt_get_entry()` is `c80878c320` (`x86/mm: don't open-code p2m_is_pod()`); not fixed upstream.
  - `xsa-history.tsv`: none of `XSA-27`, `XSA-125`, `XSA-154`, `XSA-378`, `XSA-538` address unlocked `p2m_pt_get_entry()` double-reads or `p2m_teardown()` UAF.
  - Tracker grep (`/srv/qubes-lab/tracker` on `aws`): **duplicate of `XF44-0108` (`X44-0108-01`)** in `/srv/qubes-lab/tracker/work/XF44-0108/FINDINGS.md`, which identified the same unlocked `get_gfn_query_unlocked()` -> `ept_get_entry()` / `p2m_pt_get_entry()` teardown UAF and non-atomic double-reads on `r44`.

- **Comparison with `r44`:**
  - `trees/r44/xen/arch/x86/mm/p2m-pt.c:768-934` has the exact same `p2m_pt_get_entry()` code (zero diff in `p2m_pt_get_entry()` between `r43` and `r44`).

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/mm/p2m-pt.c:p2m_pt_get_entry -k 10`:
    - `xen/arch/x86/mm/p2m-ept.c:ept_get_entry` (`1005-1114`): **same defect** on Intel EPT — `ept_get_entry()` reads `table[...].recalc` non-atomically (`p2m-ept.c:1042`) before `ept_next_level()` and reads leaf fields (`sa_p2mt`, `recalc`, `access`, `mfn`) non-atomically (`p2m-ept.c:1086-1095`), and shares the same `p2m_teardown()` UAF when called via `get_gfn_query_unlocked()`.
    - `xen/arch/x86/mm/p2m.c:p2m_get_page_from_gfn` (`366-404`): clean; holds `p2m_read_lock(p2m)` around the `locked = 0` fast-path call (`p2m.c:383`) and `gfn_lock` on the slow path.
    - `xen/arch/x86/mm/p2m.c:p2m_get_gfn_type_access` (`280-322`): this is the shared dispatcher that skips locking when `locked == false`.
    - `xen/arch/x86/mm/altp2m.c:altp2m_get_effective_entry` (`156-190`): altp2m is off under Qubes defaults; acquires `p2m_lock` on callers.
  - `xenidx.py query --tree r43 "walk p2m page table entries without locking or atomic read racing with page table free" -k 10`:
    - `xen/arch/x86/mm/p2m-ept.c:ept_walk_table` (`1116-1165`): **same pattern** — walks EPT unlocked without `read_atomic` (`p2m-ept.c:1145-1154`), only called on fatal `ept_handle_violation` before `domain_crash(d)` (diagnostic path on Intel EPT).
    - `xen/arch/x86/mm/p2m.c:p2m_flush_table_locked` (`1357-1399`): holds `p2m_lock` (`ASSERT(p2m_locked_by_me(p2m))` at line 1363) and is nested-p2m only.
    - `xen/arch/x86/mm/hap/nested_hap.c:nestedhap_walk_L0_p2m` (`107-141`) and `nsvm_hap_walk_L1_p2m` (`1196-1219`): nested HVM is disabled under Qubes defaults.

- **Optional features / modes / parameters:**
  - AMD SVM / HAP (`p2m-pt.c`): active by default on AMD hosts (`xen/.config`: `CONFIG_HVM=y`, `CONFIG_SHADOW_PAGING=n`; `p2m-basic.c:43-46`); guest cannot change it.
  - Multi-vCPU guest (`vcpus >= 2`): Qubes default is `vcpus = 2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`, `templates/libvirt/xen.xml:20`); guest cannot change it.
  - `CONFIG_DOMU_MAX_ORDER` / `memop-max-order`: Xen x86 default is `PAGETABLE_ORDER` = `9` (`xen/arch/x86/include/asm/config.h`), not overridden in Qubes `qubes-vmm-xen`; guest cannot change it.
  - PV64 Linux stubdom for HVM qubes: Qubes default (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `linux-stubdom` defaults to `True`); guest cannot change it.
  - `CONFIG_XSM`: unset (`# CONFIG_XSM is not set` in `r43/xen/.config`), so dummy policy applies; guest cannot change it.

- **Ratings:**
  - `defect: high` — Unlocked P2M walks perform non-atomic multi-reads of live PTEs and dereference immediately freed page-table MFNs with no RCU grace period, directly violating memory safety in Xen's P2M walker.
  - `trigger under Qubes defaults: high` — Both `HVMOP_get_mem_type` / `hvmemul_*` and `XENMEM_populate_physmap(extent_order = 9)` are reachable under default Qubes OS 4.3 AMD settings by any 2-vCPU HVM/PVH qube (double-read into guest RAM) and by a compromised PV stubdom during target teardown (UAF).

---

## LEAD X43-0043-02 | xen/arch/x86/mm/p2m-pt.c:188 | Superpage replacement frees L1 P2M tables via p2m_free_entry() without decrementing p2m->ioreq.entry_count

- **Attacker-to-line call chain:**
  1. Setup (compromised PV stubdom on its target HVM qube `d`, or legitimate QEMU stubdom if it maps `HVMMEM_ioreq_server`):
     - `do_dm_op()` -> `XEN_DMOP_map_mem_type_to_ioreq_server` (`xen/arch/x86/hvm/dm.c:409`) -> `ioreq_server_map_mem_type()` -> `p2m_set_ioreq_server()` (`xen/arch/x86/mm/p2m.c:159-207`, binds `p2m->ioreq.server`).
     - `do_dm_op()` -> `XEN_DMOP_set_mem_type` (`xen/arch/x86/hvm/dm.c:220-276`) with `mem_type = HVMMEM_ioreq_server` on a 4 KiB GFN inside a 2 MiB-aligned range `[G0, G0 + 512)` -> `p2m_change_type_one()` (`p2m.c:801-817`) -> `p2m_set_entry(..., PAGE_ORDER_4K, p2m_ioreq_server, ...)` -> `p2m_pt_set_entry()` (`p2m-pt.c:701`) -> `write_p2m_entry(..., level = 1)` -> `p2m_entry_modify(..., level = 1)` (`xen/arch/x86/include/asm/p2m.h:1044`) increments `p2m->ioreq.entry_count++`.
  2. Trigger (either the HVM qube `d` itself via `DOMID_SELF` or its compromised PV stubdom targeting `d`):
     - `do_memory_op()` -> `XENMEM_decrease_reservation` (frees 512 unrelated pages so `d->tot_pages + 512 <= d->max_pages`), then `XENMEM_populate_physmap` (`xen/common/memory.c:158-296`) with `extent_order = 9` (`<= max_order(curr_d)` = `CONFIG_DOMU_MAX_ORDER` = `9`, `memory.c:171`) and `gpfn = G0` (2 MiB-aligned).
     - `alloc_domheap_pages(d, 9, ...)` (`memory.c:274`) returns a 2 MiB-aligned `mfn`.
     - `guest_physmap_add_page(d, _gfn(G0), mfn, 9)` (`memory.c:295`, `physmap.c:53`) -> `p2m_add_page(d, _gfn(G0), mfn, 9, p2m_ram_rw)` (`p2m.c:605-740`).
     - In `p2m_add_page()` (`p2m.c:638-699`), `p2m_is_special(p2m_ioreq_server)` is false (`asm/p2m.h:146-148`) and `p2m_is_ram(p2m_ioreq_server)` is true (`asm/p2m.h:88`), so it proceeds to `p2m_set_entry(p2m, _gfn(G0), mfn, 9, p2m_ram_rw, ...)` (`p2m.c:740`).
     - `p2m_set_entry()` (`p2m.c:418-427`) selects `order = PAGE_ORDER_2M` and calls `p2m_pt_set_entry(p2m, _gfn(G0), mfn, PAGE_ORDER_2M, p2m_ram_rw, ...)` (`p2m-pt.c:565-766`).
     - `p2m_pt_set_entry()` (`p2m-pt.c:712-741, 760-761`) saves `intermediate_entry = *p2m_entry`, calls `write_p2m_entry(..., level = 2)` (`p2m-pt.c:737`), and frees the L1 page table via `p2m_free_entry(p2m, &intermediate_entry, PAGE_ORDER_2M)` (`p2m-pt.c:188-206, 761`).

- **What the attacker controls and what goes wrong:**
  - The attacker controls `gpfn` (2 MiB-aligned enclosing an L1 table containing `p2m_ioreq_server` entries) and `extent_order = 9` in `XENMEM_populate_physmap` (and a compromised stubdom also controls `XEN_DMOP_map_mem_type_to_ioreq_server` / `XEN_DMOP_set_mem_type`).
  - Quoted code (`xen/arch/x86/mm/p2m-pt.c:188-206` and `723-741, 760-761`):
    ```c
    static void
    p2m_free_entry(struct p2m_domain *p2m, l1_pgentry_t *p2m_entry, int page_order)
    {
        /* End if the entry is a leaf entry. */
        if ( page_order == PAGE_ORDER_4K
             || !(l1e_get_flags(*p2m_entry) & _PAGE_PRESENT)
             || (l1e_get_flags(*p2m_entry) & _PAGE_PSE) )
            return;

        if ( page_order > PAGE_ORDER_2M )
        {
            l1_pgentry_t *l3_table = map_domain_page(l1e_get_mfn(*p2m_entry));

            for ( int i = 0; i < L3_PAGETABLE_ENTRIES; i++ )
                p2m_free_entry(p2m, l3_table + i, page_order - 9);
            unmap_domain_page(l3_table);
        }

        p2m_free_ptp(p2m, l1e_get_page(*p2m_entry));
    }
    ```
    ```c
        /* p2m_pt_set_entry(), lines 723-740, 760-761: */
            else
            {
                iommu_old_flags = ~0;
                intermediate_entry = *p2m_entry;
            }
        }

        check_entry(mfn, p2mt, p2m_flags_to_type(flags), page_order);
        l2e_content = ...;
        entry_content.l1 = l2e_content.l2;

        rc = write_p2m_entry(p2m, gfn, p2m_entry, entry_content, 2);
        if ( rc )
            goto out;
        ...
        if ( l1e_get_flags(intermediate_entry) & _PAGE_PRESENT )
            p2m_free_entry(p2m, &intermediate_entry, page_order);
    ```
  - Note also that `check_entry()` (`p2m-pt.c:551`, `ASSERT(old != p2m_ioreq_server)`) only sees the intermediate L2/L3 entry's type (`0` = `p2m_ram_rw`), not the L1 leaves inside the table, and `p2m_entry_modify()` (`asm/p2m.h:1034`) immediately returns `0` whenever `level != 1`. The identical path exists for `PAGE_ORDER_1G` at `p2m-pt.c:632-667`.
  - Consequences:
    - `shown`: **Permanent leak of `p2m->ioreq.entry_count`:** All `p2m_ioreq_server` leaf entries inside the freed L1 table are destroyed without decrementing `p2m->ioreq.entry_count`, leaving `entry_count > 0` permanently even when zero `p2m_ioreq_server` entries exist in the P2M.
    - `shown`: **Permanent `-EBUSY` on ioreq server re-bind and log-dirty:** Once the ioreq server unmaps (`flags = 0`), `p2m_set_ioreq_server()` (`p2m.c:194`) and `hap_enable_log_dirty()` (`hap/hap.c:178`) both check `read_atomic(&p2m->ioreq.entry_count)` and permanently fail with `-EBUSY` for the lifetime of `d`.
    - `shown`: **Amplified full-P2M scan on unmap:** When `XEN_DMOP_map_mem_type_to_ioreq_server(flags = 0)` runs (`hvm/dm.c:422-440`), `while ( read_atomic(&p2m->ioreq.entry_count) && first_gfn <= p2m->max_mapped_pfn )` cannot stop early and must call `p2m_finish_type_change()` 4 KiB at a time up to `p2m->max_mapped_pfn` (which `d` or its stubdom can inflate to `(1UL << 36) - 1` = 68.7 billion via a single high-GFN `XENMEM_add_to_physmap` / `XENMEM_populate_physmap`, causing hours of preemptible `-ERESTART` spinning during stubdom unmap/reset).
    - `inferred`: No host crash or cross-domain memory corruption occurs directly from `p2m->ioreq.entry_count` overcount (`entry_count` is 64-bit unsigned and `p2m_teardown` does not assert it is zero); impact is domain/stubdom DoS and broken migration/ioreq-server re-attachment.

- **Preconditions under Qubes defaults:**
  - AMD x86_64 host (`p2m-pt.c`; Intel hosts have the identical bug in `p2m-ept.c`).
  - An HVM qube `d` with a PV64 stubdom (default for Qubes HVM qubes). Either the stubdom is compromised (in threat model, can map `HVMMEM_ioreq_server` and invoke `XENMEM_populate_physmap` order 9 directly on `d`), or the stubdom's QEMU maps at least one page as `HVMMEM_ioreq_server` and the HVM qube `d` calls `XENMEM_populate_physmap(extent_order = 9)`.
  - `CONFIG_DOMU_MAX_ORDER = 9`, `CONFIG_HVM=y`, `CONFIG_XSM=n`.
  - Not established: whether Qubes's default QEMU inside `stubdom-linux` uses `XEN_DMOP_map_mem_type_to_ioreq_server` (`HVMMEM_ioreq_server`) during normal operation without stubdom compromise (marked `unknown` below).

- **Decisive observation for a lab test:**
  - On an AMD Qubes 4.3 host with an HVM domain `d` and stubdom: bind an ioreq server to `HVMMEM_ioreq_server`, mark one 4 KiB GFN `G0` (2 MiB-aligned) as `HVMMEM_ioreq_server`, free 512 unrelated pages, invoke `XENMEM_populate_physmap(extent_order = 9, gpfn = G0)`, then unmap `HVMMEM_ioreq_server` (`flags = 0`) and attempt to re-map `HVMMEM_ioreq_server` (`flags = XEN_DMOP_IOREQ_MEM_ACCESS_WRITE`) or enable log-dirty (`XEN_DOMCTL_SHADOW_OP_ENABLE_LOGDIRTY`). Observe both permanently returning `-EBUSY` because `p2m->ioreq.entry_count` remained `1`.

- **Duplicate search:**
  - Upstream `git log -L 185,206:xen/arch/x86/mm/p2m-pt.c` on `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): last touched by `846be9ef30` (`x86/mm: Introduce and use l?e_{get,from}_mfn()`); not fixed upstream.
  - `xsa-history.tsv`: not covered by any historical XSA.
  - Tracker grep (`/srv/qubes-lab/tracker` on `aws`): **duplicate of tracker `11327-08` / `XF44-0108` (`X44-0108-02`) / `XF44-0123` (`X44-0123-03`)** (see `/srv/qubes-lab/tracker/work/XV-013/VERIFY.md:190-191` and `XF44-0108/FINDINGS.md:69-70`).

- **Comparison with `r44`:**
  - `trees/r44/xen/arch/x86/mm/p2m-pt.c` has the exact same `p2m_free_entry()` (`188-206`) and `p2m_pt_set_entry()` superpage overwrite logic (`631-764`).

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/mm/p2m-pt.c:p2m_free_entry -k 10`:
    - `xen/arch/x86/mm/p2m-ept.c:ept_free_entry` (`225-241`) + `ept_set_entry` (`878,953,991-992`): **same defect** on Intel EPT — `atomic_write_ept_entry(..., target = 1)` passes `level = 2` to `p2m_entry_modify()` (exits early) and `ept_free_entry()` frees the L1 table without decrementing `p2m->ioreq.entry_count`.
    - `xen/arch/x86/mm/p2m.c:p2m_remove_entry` (`523-582`): all callers pass `order = 0` (`PAGE_ORDER_4K`), so not currently reachable at superpage order.
    - `xen/arch/x86/mm/p2m-basic.c:p2m_teardown` (`148-194`): runs only on domain destruction after `relinquish_p2m_mapping()`.
    - `xen/arch/x86/mm/p2m.c:p2m_flush_table_locked` (`1357-1399`): nested-p2m only (`!p2m_is_hostp2m(p2m)`).
  - `xenidx.py query --tree r43 "free intermediate page tables when replacing with superpage without leaf accounting" -k 10`:
    - Checked `vcpu_destroy_pagetables`, `iommu_free_pgtables`, `cleanup_cpu_root_pgt`, `p2m_free_ptp`, `free_xen_pagetable`, `p2m_teardown`, `hap_free_p2m_page`: none overwrite live L1 P2M tables with superpages while skipping `p2m_entry_modify()`.

- **Optional features / modes / parameters:**
  - AMD SVM / HAP (`p2m-pt.c`): default on AMD hosts (`xen/.config`: `CONFIG_HVM=y`, `CONFIG_SHADOW_PAGING=n`); guest cannot change it.
  - `CONFIG_DOMU_MAX_ORDER` (`9` = 2 MiB): Xen x86 default (`xen/arch/x86/include/asm/config.h`); guest cannot change it.
  - `hap_has_2mb` (`opt_hap_2mb`): defaults to `true` on x86 HAP hardware; guest cannot change it.
  - PV64 stubdom for HVM qubes: Qubes default (`qubes-core-admin/templates/libvirt/xen.xml:196-197`); guest cannot change it.
  - Uncompromised QEMU using `HVMMEM_ioreq_server`: `unknown` (not verified in Qubes stubdom QEMU config; however, a compromised stubdom is explicitly in the threat model and can invoke `XEN_DMOP_map_mem_type_to_ioreq_server` and `XEN_DMOP_set_mem_type` directly).

- **Ratings:**
  - `defect: high` — Clear reference-count accounting bug in both `p2m-pt.c` and `p2m-ept.c` where superpage replacement frees L1 tables while skipping `p2m_entry_modify()` on L1 leaves.
  - `trigger under Qubes defaults: medium` — Directly triggerable by a compromised PV stubdom on an AMD HVM qube (or by an HVM qube if QEMU uses `HVMMEM_ioreq_server`), though impact is limited to domain-scoped `ioreq.entry_count` leak / `-EBUSY` / unmap-scan hang rather than host crash or cross-domain compromise.

---

## LEAD X43-0043-03 | xen/arch/x86/mm/p2m-pt.c:172 | Incomplete XSA-538 hardening: p2m_find_entry() retains u32 index truncation and lacks array_index_nospec()

- **Attacker-to-line call chain:**
  1. Any HVM or PVH qube (or PV stubdom on its target HVM qube) on an AMD host invokes `do_memory_op()` -> `XENMEM_populate_physmap` (`xen/common/memory.c:158-296`, `gpfn` is 64-bit guest-controlled) or `XENMEM_add_to_physmap` (`xen/common/memory.c:855-873`).
  2. `guest_physmap_add_page()` (`physmap.c:53`) -> `p2m_add_page()` (`p2m.c:605-740`; `p2m->get_entry()` at `p2m.c:640` returns `INVALID_MFN`, `p2m_mmio_dm` for `gfn > max_mapped_pfn`) -> `p2m_set_entry()` (`p2m.c:407-427`) -> `p2m_pt_set_entry()` (`p2m-pt.c:565-620`).
  3. `p2m_pt_set_entry()` checks `if ( gfn >> (L4_PAGETABLE_SHIFT + PAGETABLE_ORDER - PAGE_SHIFT) ) return -EINVAL;` (`p2m-pt.c:597-598`, added by `0512-xsa538.patch`, **no `evaluate_nospec()`**).
  4. Immediately after (`p2m-pt.c:618`), `do_recalc(p2m, gfn)` (`p2m-pt.c:390-406`) calls `p2m_find_entry(table, &remainder, gfn, 27, 512)` (`p2m-pt.c:169-184`, **no `array_index_nospec()`**), then dereferences `*pent` (`p2m-pt.c:406`), and on `p2m_next_level()` (`p2m-pt.c:224-301`) passes `l1e_get_mfn(*p2m_entry)` to `map_domain_page()`.

- **What the attacker controls and what goes wrong:**
  - The attacker controls the full 64-bit `gfn`, so `index = *gfn_remainder >> 27` (`p2m-pt.c:174`) can be any attacker-chosen 32-bit value `0..0xffffffff` (offset up to +32 GiB from `table` in Xen's directmap).
  - Quoted code (`xen/arch/x86/mm/p2m-pt.c:169-184` and `597-599, 618`):
    ```c
    static l1_pgentry_t *
    p2m_find_entry(void *table, unsigned long *gfn_remainder,
                       unsigned long gfn, uint32_t shift, uint32_t max)
    {
        u32 index;

        index = *gfn_remainder >> shift;
        if ( index >= max )
        {
            P2M_DEBUG("gfn=%#lx out of range "
                      "(gfn_remainder=%#lx shift=%d index=%#x max=%#x)\n",
                      gfn, *gfn_remainder, shift, index, max);
            return NULL;
        }
        *gfn_remainder &= (1 << shift) - 1;
        return (l1_pgentry_t *)table + index;
    }
    ```
    ```c
    /* p2m_pt_set_entry(), lines 597-598, 618: */
    if ( gfn >> (L4_PAGETABLE_SHIFT + PAGETABLE_ORDER - PAGE_SHIFT) )
        return -EINVAL;
    ...
    rc = do_recalc(p2m, gfn);
    ```
  - Consequences:
    - `shown` (latent / defense-in-depth in `r43`; **architecturally exploitable in `r44`**): `p2m_find_entry()` still assigns the 64-bit value `*gfn_remainder >> shift` to `u32 index` (`p2m-pt.c:172-174`), silently discarding bits `[63:59]` when `shift == 27`. In `r43`, `0512-xsa538.patch` (`p2m-pt.c:597-598`) blocks `gfn >= 2^36` in `p2m_pt_set_entry()`, and all other `r43` callers bound `gfn < 2^52 < 2^59`, so the architectural `u32` truncation is not reachable in `r43`, but `p2m_find_entry()` itself remains broken for any caller passing `gfn >= 2^59` (including `r44`, which lacks `0512-xsa538.patch`).
    - `shown`: **Missing Spectre v1 hardening (`evaluate_nospec` / `array_index_nospec`):** Unlike `p2m_pt_get_entry()` (which masks offsets with `& 0x1ff` via `l{4,3,2,1}_table_offset()`), `p2m_pt_set_entry:597` and `p2m_find_entry:175` rely solely on conditional branches without `evaluate_nospec()` or `array_index_nospec(index, max)` despite `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` in Qubes `xen/.config`.
    - `inferred`: If both conditional branches (`p2m-pt.c:597` and `p2m-pt.c:175`) are mispredicted under Spectre v1 training with valid GFNs followed by an out-of-range `gfn = (offset << 27)`, `do_recalc()` (`p2m-pt.c:406`) speculatively reads `(l1_pgentry_t *)table + offset` (arbitrary offset up to +32 GiB past the L4 root page in Xen's directmap), branches on `_PAGE_PRESENT` / `_PAGE_PSE`, and if `_PAGE_PRESENT && !_PAGE_PSE` feeds the out-of-bounds 40-bit MFN into `p2m_next_level()` -> `map_domain_page()` (`p2m-pt.c:301`), creating a dependent speculative load indexed by out-of-bounds host memory.

- **Preconditions under Qubes defaults:**
  - AMD x86_64 host (`p2m-pt.c` active for HVM and PVH qubes); `CONFIG_HVM=y`, `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`.
  - Any HVM or PVH qube (no stubdom or passthrough required).
  - Not established: whether the speculative window across `p2m_pt_set_entry:597` -> `do_recalc` (`map_domain_page` + `p2m_find_entry:175`) is wide enough on AMD Zen 3/4/5 microarchitectures to reach `p2m_next_level:301` before the `gfn >> 36` branch resolves (note that `map_domain_page()` on x86-64 is a pure directmap offset computation `mfn_to_virt()`, adding very few instructions between line 597 and line 406).

- **Decisive observation for a lab test:**
  - Architectural check (`r43` vs `r44`): confirm `XENMEM_populate_physmap` with `gpfn = (1UL << 59) | valid_gfn` returns `-EINVAL` in `r43` (proving `0512-xsa538.patch` blocks architectural truncation in `r43`) while succeeding and aliasing in `r44`.
  - Speculative check (`r43`): on bare-metal AMD (`amd1bm`, KSM off), check via disassembly of `xen-syms` that no `lfence` or `sbb`/`and` nospec mask (`array_index_nospec`) is emitted between `p2m_pt_set_entry:597` and the dereference in `do_recalc:406`, and measure whether trained misprediction of `gfn >> 36` + `index >= 512` induces cache-line side effects on the speculative target `table + offset`.

- **Duplicate search:**
  - Upstream `git log -L 168,184:xen/arch/x86/mm/p2m-pt.c` on `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): last touched by `8a858447e9` (`printk: prefer %#x et at over 0x%x`); `p2m_find_entry()` still has `u32 index` and no `array_index_nospec()`.
  - `xsa-history.tsv`: `XSA-538` (`366ad1900b11` / `0512-xsa538.patch`) added `if ( gfn >> 36 ) return -EINVAL;` in `p2m_pt_set_entry()` (`p2m-pt.c:597-598`) without fixing `p2m_find_entry()`'s `u32 index` or adding nospec hardening.
  - Tracker grep (`/srv/qubes-lab/tracker` on `aws`): `XF44-0123` (`X44-0123-01`) reported the architectural XSA-538 gap in `r44`; the Spectre v1 / missing `array_index_nospec` + `evaluate_nospec` aspect in `r43` is not separately tracked.

- **Comparison with `r44`:**
  - `trees/r44/xen/arch/x86/mm/p2m-pt.c:169-184` has the exact same `p2m_find_entry()` (`u32 index`, no `array_index_nospec()`), AND lacks `0512-xsa538.patch` at `p2m_pt_set_entry:597-598` (so `r44` is also architecturally vulnerable to XSA-538).

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/mm/p2m-pt.c:p2m_find_entry -k 10`:
    - `xen/arch/x86/mm/p2m-pt.c:p2m_pt_get_entry` (`769-935`): safe against speculative OOB indexing because `l{4,3,2,1}_table_offset(addr)` masks with `& 0x1ff`.
    - `xen/arch/x86/mm/p2m-ept.c:ept_get_entry` (`1005-1114`) + `ept_next_level` (`309-360`): **analogous variant on Intel EPT** — `ept_set_entry()` (`p2m-ept.c:821`) checks `(u64)gfn >> ((ept->wl + 1) * 9)` without `evaluate_nospec()`, `ept_get_entry()` (`p2m-ept.c:1026`) checks `gfn > p2m->max_mapped_pfn` without `evaluate_nospec()`, and `ept_next_level()` (`p2m-ept.c:320-325`) computes `u32 index = *gfn_remainder >> shift; ASSERT(index < 512); ept_entry = (*table) + index;` with neither a release bounds check nor `array_index_nospec()`.
    - `xen/arch/x86/mm/p2m.c:p2m_set_entry`, `p2m_remove_entry`, `set_typed_p2m_entry`, `set_mmio_p2m_entry`: delegate indexing to `p2m->set_entry` / `p2m->get_entry`.
  - `xenidx.py query --tree r43 "page table index bounds check truncating 64-bit frame number to 32-bit without array_index_nospec" -k 10`:
    - Checked `get_paged_frame` (`common/grant_table.c:498-533`), `array_index_mask_nospec` (`asm/nospec.h:50-60`), `populate_pt_range`, `region_to_pages`: no other `u32` GFN truncation pattern found in those hits.

- **Optional features / modes / parameters:**
  - AMD SVM / HAP (`p2m-pt.c`): default on AMD hosts (`CONFIG_HVM=y`, `CONFIG_SHADOW_PAGING=n`); guest cannot change it.
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`: enabled in Qubes `r43/xen/.config`; guest cannot change them.

- **Ratings:**
  - `defect: medium` — Architectural XSA-538 truncation is blocked in `r43` by `0512-xsa538.patch`, but `p2m_find_entry()` retains the unsafe `u32 index` type and neither `p2m_pt_set_entry:597` nor `p2m_find_entry:175` applies `evaluate_nospec()` / `array_index_nospec()` on a guest-controlled directmap pointer index.
  - `trigger under Qubes defaults: low` — Reachable by any AMD HVM/PVH qube, but exploiting the remaining issue in `r43` requires a Spectre v1 branch misprediction across two guards plus a microarchitectural side channel (and `r43` is not architecturally vulnerable to XSA-538).
