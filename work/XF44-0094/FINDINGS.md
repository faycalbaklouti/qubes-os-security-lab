# Findings for Chunk X44-0094 (`xen/arch/x86/pv/grant_table.c:1-333`, tree `r44`)

Scope note (`scope.tsv` check): `scope.tsv` lists `xen/arch/x86/pv/grant_table.c` as "used by every qube and by its backends". In `xen/arch/x86/include/asm/grant_table.h:21-23,30-32`, `create_grant_host_mapping()` and `replace_grant_host_mapping()` route to `pv/grant_table.c` only when `!paging_mode_external(current->domain)`. Under Qubes OS defaults, HVM and PVH qubes (including HVM driver domains `sys-net` and `sys-usb`) use external paging and execute `xen/arch/x86/hvm/grant_table.c` instead; only PV64 Linux stubdomains (`LIBXL_DOMAIN_TYPE_PV`, untrusted) and PV64 `dom0` (trusted) execute `pv/grant_table.c` directly.

---

## LEAD X44-0094-01 | xen/arch/x86/pv/grant_table.c:122 | create_grant_pv_mapping drops foreign writable PV page type without flushing caller TLB

- **Path from attacker to the line:**
  1. Untrusted PV64 domain `S2` (e.g., a PV64 Linux stubdomain) issues hypercall `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref, uop, count)` -> `do_grant_table_op()` (`xen/common/grant_table.c:3723-3736`).
  2. `gnttab_map_grant_ref()` (`xen/common/grant_table.c:1386-1407`) copies `op` from guest and calls `map_grant_ref(&op)` (`xen/common/grant_table.c:1400`).
  3. `map_grant_ref()` (`xen/common/grant_table.c:1004-1229`) takes a page reference and (when `gnttab_host_mapping_get_page_type()` is true) `PGT_writable_page` type reference on the newly mapped frame, then calls `create_grant_host_mapping(op->host_addr, mfn, op->flags, 0)` (`xen/common/grant_table.c:1224`).
  4. `create_grant_host_mapping()` (`xen/arch/x86/include/asm/grant_table.h:17-24`) sees `!paging_mode_external(current->domain)` and calls `create_grant_pv_mapping(addr, frame, flags, cache_flags)` (`xen/arch/x86/pv/grant_table.c:37-126`).
  5. After replacing `*pl1e` (`ol1e` -> `nl1e`) with `UPDATE_ENTRY()` (`xen/arch/x86/pv/grant_table.c:100-101`) and unlocking/putting/unmapping the L1 page (`:115-119`), line 122 calls `put_page_from_l1e(ol1e, currd)` (`xen/arch/x86/mm.c:1190-1240`), which calls `put_page_and_type(page)` (`xen/arch/x86/mm.c:1235-1237`) -> `_put_page_type()` (`xen/arch/x86/mm.c:2823-2873`).

- **What the attacker controls and what goes wrong:**
  - `S2` controls `op->host_addr` (selecting an L1 PTE slot that currently holds an active writable grant mapping to a page `P` owned by another PV64 domain `S1`) and `op->flags` (including `GNTMAP_host_map`, optionally `GNTMAP_contains_pte` / `GNTMAP_application_map`), and `S1` controls granting `P` writable (`GTF_permit_access` without `GTF_readonly`) and subsequently requesting a page-type transition on `P` (e.g., `MMUEXT_PIN_L1_TABLE` via `do_mmuext_op()`, `xen/arch/x86/mm.c:3548-3580`).
  - Quoted code (`xen/arch/x86/pv/grant_table.c:100-125`):
    ```c
        ol1e = *pl1e;
        if ( UPDATE_ENTRY(l1, pl1e, ol1e, nl1e, gl1mfn, curr, 0) )
        {
            ASSERT(!cache_flags || is_iomem_page(frame));

            rc = GNTST_okay;
        }

     out_unlock:
        page_unlock(page);
     out_put:
        put_page(page);
     out_unmap:
        unmap_domain_page(pl1e);

        if ( rc == GNTST_okay )
            put_page_from_l1e(ol1e, currd);

     out:
        return rc;
    ```
  - Quoted `put_page_from_l1e()` (`xen/arch/x86/mm.c:1220-1240`):
    ```c
    #if _PAGE_GNTTAB
        if ( (l1e_get_flags(l1e) & _PAGE_GNTTAB) &&
             !l1e_owner->is_shutting_down && !l1e_owner->is_dying )
        {
            gprintk(XENLOG_WARNING,
                    "Attempt to implicitly unmap %pd's grant PTE %" PRIpte "\n",
                    l1e_owner, l1e_get_intpte(l1e));
            pv_inject_hw_exception(X86_EXC_GP, 0);
        }
    #endif

        if ( (l1e_get_flags(l1e) & _PAGE_RW) &&
             ((l1e_owner == pg_owner) || !paging_mode_external(pg_owner)) )
            put_page_and_type(page);
        else
            put_page(page);
    ```
  - Quoted `_get_page_type()` TLB flush (`xen/arch/x86/mm.c:3030-3071`):
    ```c
        if ( unlikely((x & PGT_count_mask) == 0) )
        {
            struct domain *d = page_get_owner(page);
            ...
            if ( (x & PGT_type_mask) != type && ... )
            {
                cpumask_t *mask = this_cpu(scratch_cpumask);

                BUG_ON(in_irq());
                cpumask_copy(mask, d->dirty_cpumask);

                /* Don't flush if the timestamp is old enough */
                tlbflush_filter(mask, page->tlbflush_timestamp);

                if ( unlikely(!cpumask_empty(mask)) )
                    flush_mask(mask, ...);
            }
        }
    ```
  - Consequences:
    - `shown`: When `ol1e` is a writable (`_PAGE_RW`) mapping of a page `P` owned by a foreign PV domain `S1` (`pg_owner == S1 != currd == S2`, `!paging_mode_external(S1)`), `create_grant_pv_mapping()` overwrites `*pl1e` and calls `put_page_from_l1e(ol1e, currd)` at `:122` without flushing `currd->dirty_cpumask`, and neither `put_page_from_l1e()` nor `gnttab_map_grant_ref()` performs a TLB flush. In contrast, explicit grant unmap (`gnttab_unmap_grant_ref()` at `xen/common/grant_table.c:1723`, `gnttab_unmap_and_replace()` at `:1788`, and `map_grant_ref()` `undo_out` at `:1342`) always calls `gnttab_flush_tlb(current->domain)` before releasing `put_page_type(pg)`.
    - `shown`: In release builds (`NDEBUG`, Qubes default `# CONFIG_DEBUG is not set`), `_PAGE_GNTTAB` is `0` (`xen/arch/x86/include/asm/page.h:336-341`), so the debug `#GP` warning is compiled out. (Even in debug builds, commit `f61c54967f` only injects `#GP` without crashing the domain and still executes `put_page_and_type(page)`.)
    - `shown`: `put_page_and_type(P)` decrements `P`'s `PGT_writable_page` type count to `0` and only records `P->tlbflush_timestamp` (`_put_page_type()`, `xen/arch/x86/mm.c:2857`). When `S1` subsequently calls `get_page_type(P, PGT_l1_page_table)` (e.g., via `MMUEXT_PIN_L1_TABLE` or installing `P` into an L2 entry), `_get_page_type()` (`xen/arch/x86/mm.c:3032,3050`) copies only `S1->dirty_cpumask` into `mask`. Because `__context_switch()` (`xen/arch/x86/domain.c:2121-2161`) clears `pd->dirty_cpumask` when switching away from `pd`, any pCPU `C1` currently running `S2` is absent from `S1->dirty_cpumask` and receives no TLB flush IPI.
    - `shown`: On AMD CPUs and Intel CPUs with `RDCL_NO`, `opt_xpti_domu` defaults to `0` (`xen/arch/x86/spec_ctrl.c:386-392`), so hypercall entry/exit does not switch CR3 or flush `C1`'s TLB. On Meltdown-vulnerable Intel CPUs where `opt_xpti_domu = 1` and `cpu_has_pcid && use_invpcid`, `opt_pcid` defaults to `PCID_XPTI` (`xen/arch/x86/pv/domain.c:60,417-429`), setting `X86_CR3_NOFLUSH` on XPTI CR3 switches (`xen/arch/x86/pv/domain.c:557-558`, `xen/arch/x86/include/asm/pv/domain.h:49`), so `C1`'s TLB entry for `ol1e` also survives hypercall return without being flushed. Therefore, `S2` retains a live hardware writable TLB translation to `P` even with `max_vcpus = 1`.
    - `inferred`: Once `S1` promotes `P` to a validated `PGT_l1_page_table` (or `PGT_l2/l3/l4_page_table` / `PGT_seg_desc_page`), `S2` can write directly to `P` through its stale writable TLB entry, installing arbitrary unvalidated PTEs into `S1`'s active page table and giving `S1` arbitrary host physical memory read/write (Xen hypervisor and dom0 compromise).

- **Preconditions under Qubes defaults:**
  - Two untrusted PV64 domains (`S1` and `S2`) running concurrently on two distinct physical CPUs (`C0 != C1`), colluding so `S1` grants page `P` writable to `S2` and ignores `GTF_writing` when promoting `P` to `PGT_l1_page_table`. Under Qubes OS defaults, every HVM qube (including `sys-net` and `sys-usb` because any qube with assigned PCI devices defaults to `virt_mode = "hvm"` in `qubes-core-admin/qubes/vm/qubesvm.py:261-263`) runs a PV64 Linux stubdomain (`LIBXL_DOMAIN_TYPE_PV`, `tools/libs/light/libxl_dm.c:2070,2082`).
  - `CONFIG_XSM` is disabled (`# CONFIG_XSM is not set` in `xen/.config`), so `xsm_grant_mapref()` (`xen/include/xsm/dummy.h:194-199`) uses `XSM_HOOK` and permits any two PV64 stubdomains to grant/map pages to each other.
  - `CONFIG_DEBUG` is disabled (`# CONFIG_DEBUG is not set`), so `_PAGE_GNTTAB == 0`.
  - Host CPU either has `opt_xpti_domu == 0` (all AMD CPUs and Intel CPUs with `RDCL_NO`) or has PCID+INVPCID with default `opt_pcid = PCID_XPTI` (Haswell+ Intel CPUs), so single-vCPU stubdomain `S2` (`max_vcpus = 1`, `libxl_dm.c:2085`) preserves its TLB across `GNTTABOP_map_grant_ref`.
  - What could not be established: whether a single compromised PV64 stubdomain without a colluding second PV64 domain can induce a benign PV64 grantor (such as `dom0`) to retype a page while `GTF_writing` remains set in `dom0`'s grant table (Linux `gnttab_end_foreign_access` checks `GTF_reading|GTF_writing` before freeing a granted page, so a benign Linux dom0 is not expected to retype `P` while `act->pin` keeps `GTF_writing` set).

- **Decisive observation for a lab test:**
  - Run two PV64 domains `S1` (pinned to pCPU 0) and `S2` (pinned to pCPU 1, 1 vCPU). Have `S1` grant a zeroed RAM page `P` writable to `S2`; have `S2` map it at VA `V`, touch `V` to populate pCPU 1's TLB, and overwrite `V` by calling `GNTTABOP_map_grant_ref` for another grant at the same `host_addr = V`. Observe that `S1` succeeds in calling `MMUEXT_PIN_L1_TABLE` on `P` (`rc == 0`, proving `PGT_writable_page` dropped to 0 and `P` is now `PGT_l1_page_table | PGT_validated`) while a subsequent write by `S2` to VA `V` modifies the contents of `P` (visible to `S1` reading `P` read-only) without faulting.

- **Duplicate search:**
  - `git log -L 100,125:xen/arch/x86/pv/grant_table.c` in newest upstream (`dev-qubes` 4.23-unstable, `/srv/qubes-lab/repos/xen` on `aws`): most recent commits are `5ec86c22b4` ("x86: Remove return value from UPDATE_ENTRY"), `c1c9cae3a9` (XSA-402), and `427b9c58f5`; `put_page_from_l1e(ol1e, currd)` at line 122 without a TLB flush is unchanged and unfixed in `HEAD`.
  - `xsa-history.tsv`: only `XSA-402` (`c1c9cae3a963`) touched `xen/arch/x86/pv/grant_table.c` (no XSA for missing foreign TLB flush on implicit grant unmap).
  - Tracker grep (`/srv/qubes-lab/tracker` on `aws`): not reported. `work/EXP-U26/covered-clean.md:24` and `work/XV-PILOT-C/VERIFY.md:45` checked refcount balance of `put_page_from_l1e()` in `pv/grant_table.c`, and `verification/adversarial-review/fourth-pass/w2-1-xen-mm-gnttab-result.json:124` noted `replace_grant_pv_mapping()`'s error path only and mistakenly ruled it out as mitigated by `_put_page_type`'s `tlbflush_timestamp` (overlooking that `_get_page_type()` at `arch/x86/mm.c:3050` only flushes `page_get_owner(page)->dirty_cpumask`, not the foreign mapping domain's `dirty_cpumask`).

- **Other tree (`r43`):**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/pv/grant_table.c:99-124` (`diff -u r43 r44` differs only by `#include <asm/pv/grant_table.h>` at line 15 in `r44`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/pv/grant_table.c:create_grant_pv_mapping -k 10`:
    - `replace_grant_pv_mapping` (`pv/grant_table.c:189-323`, score `0.9024`): **same defect class** on its error path at `:320` (filed below as `LEAD X44-0094-02`).
    - `create_grant_p2m_mapping` / `replace_grant_p2m_mapping` (`hvm/grant_table.c:15-65`, scores `0.8773`, `0.8224`): checked — HVM/PVH uses EPT/P2M (`p2m_add_page`/`p2m_remove_page`, which flushes EPT via `d->dirty_cpumask`) and cannot create PV page tables; not affected by this PV `put_page_from_l1e` path.
    - `put_page_from_l1e` (`arch/x86/mm.c:1190-1240`, score `0.7770`): **root shared helper** — drops `put_page_and_type(page)` for foreign writable PV mappings (`pg_owner != l1e_owner && !paging_mode_external(pg_owner)`) without flushing `l1e_owner->dirty_cpumask`.
  - `xenidx.py query --tree r44 "overwrite PV L1 page table entry and drop page reference with put_page_from_l1e without flushing TLB" -k 15`:
    - `mod_l1_entry` (`arch/x86/mm.c:2152-2257`, score `0.8388`, via `HYPERVISOR_mmu_update` or `__do_update_va_mapping` with `UVMF_NONE`): **same variant outside this chunk** — overwrites a foreign PV grant PTE and calls `put_page_from_l1e(ol1e, pt_dom)` at `:2255` without flushing `pt_dom->dirty_cpumask` (`flush_linear_pt` in `do_mmu_update` is not set for L1 updates).
    - `demote_l1_table` (`arch/x86/mm.c:1847-1859`, score `0.7904`): **same variant outside this chunk** — unpinning/demoting an L1 page table holding a foreign writable PV grant PTE calls `put_page_from_l1e(pl1e[i], d)` at `:1856` without flushing `d->dirty_cpumask` first.
    - `ptwr_emulated_update` (`arch/x86/pv/ro-page-fault.c:212`, checked via grep of `put_page_from_l1e` callers): **same variant outside this chunk** — emulated write to a guest L1 page table calls `put_page_from_l1e(ol1e, d)` without flushing `d->dirty_cpumask`.
    - `put_page_from_l2e`/`l3e`/`l4e` (`arch/x86/mm.c:1283-1315`): only operate on page-table pages owned by the same domain (`d`), not foreign writable pages.
    - Fix implication: fixing `put_page_from_l1e()` (or tracking foreign-mapped pages so `_get_page_type()` flushes `cpu_online_map` instead of only `d->dirty_cpumask`) resolves `create_grant_pv_mapping:122`, `replace_grant_pv_mapping:320`, and all `arch/x86/mm.c` / `ro-page-fault.c` variants together.

- **Optional features, modes, and parameters:**
  - PV64 Linux stubdomains (`LIBXL_DOMAIN_TYPE_PV`): Qubes default is **enabled** for every HVM qube (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `linux-stubdom` defaults `True`; `tools/libs/light/libxl_dm.c:2070,2082`); any qube with PCI passthrough (`sys-net`, `sys-usb`) defaults to `virt_mode = "hvm"` (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`). Guest cannot change domain type.
  - Stubdomain `max_vcpus`: Qubes/libxl default is `1` (`tools/libs/light/libxl_dm.c:2085`). Guest cannot change it; this lead works with `max_vcpus = 1`.
  - `CONFIG_XSM`: Qubes default is **off** (`# CONFIG_XSM is not set` in `xen/.config`). Guest cannot change it.
  - `CONFIG_DEBUG`: Qubes default is **off** (`# CONFIG_DEBUG is not set` in `xen/.config`). Guest cannot change it (and even if on, commit `f61c54967f` only injects `#GP` and still drops `put_page_and_type`).
  - `opt_xpti_domu` / `opt_pcid`: Qubes default Xen cmdline (`qubes-anaconda/qubesos.conf:56`: `console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`) does not set `xpti=` or `pcid=`, so Xen defaults apply: `opt_xpti_domu = 0` on AMD and Intel `RDCL_NO` CPUs (`xen/arch/x86/spec_ctrl.c:386-392`), and `opt_pcid = PCID_XPTI` (`xen/arch/x86/pv/domain.c:60,427-428`) on XPTI-enabled PCID CPUs. Guest cannot change them.

- **Ratings:**
  - `defect: high` — Dropping `PGT_writable_page` on a foreign PV domain's page via `put_page_from_l1e()` without flushing the caller's TLB breaks Xen's core PV page-table-validation invariant because `_get_page_type()` flushes only `page_get_owner(page)->dirty_cpumask`, allowing direct writes into a validated live PV page table (full hypervisor/host compromise).
  - `trigger under Qubes defaults: medium` — Every default Qubes configuration runs multiple untrusted PV64 Linux stubdomains (`sys-net-dm`, `sys-usb-dm`, and any other HVM qube's stubdomain) with `CONFIG_XSM=n`, `CONFIG_DEBUG=n`, and TLB-preserving hypercall return (even with `max_vcpus = 1`), requiring no non-default Xen options; rated `medium` rather than `high` only because deterministic triggering requires two compromised PV64 stubdomains colluding across a grant (rather than a single stubdomain acting alone against dom0).

---

## LEAD X44-0094-02 | xen/arch/x86/pv/grant_table.c:320 | replace_grant_pv_mapping error path drops stolen foreign writable PV PTE before TLB flush

- **Path from attacker to the line:**
  1. Untrusted PV64 domain `S2` issues `HYPERVISOR_grant_table_op(GNTTABOP_unmap_and_replace, uop, count)` (`count` up to `GNTTAB_UNMAP_BATCH_SIZE = 32` per flush batch) -> `do_grant_table_op()` (`xen/common/grant_table.c:3755-3769`).
  2. `gnttab_unmap_and_replace()` (`xen/common/grant_table.c:1765-1792`) loops `for ( i = 0; i < c; i++ )` calling `unmap_and_replace(&op, &common[i])` (`:1781`) -> `unmap_common(common)` (`:1760`), and only invokes `gnttab_flush_tlb(current->domain)` AFTER the batch loop at `:1788` (or `:1803` on copy fault).
  3. `unmap_common()` (`xen/common/grant_table.c:1524-1529`) calls `replace_grant_host_mapping(op->host_addr, op->mfn, op->new_addr, flags)` -> `replace_grant_pv_mapping()` (`xen/arch/x86/pv/grant_table.c:189-323`).
  4. When `!(flags & GNTMAP_contains_pte)` and `new_addr != 0`, `:254` calls `steal_linear_address(new_addr, &nl1e)` (`:138-182`), which clears `new_addr`'s L1 PTE and returns it in `nl1e`.
  5. When any subsequent check on `addr` fails (`:259-260`, `:263-264`, `:267-268`, `:270-271`, or `:279-287` — trivially triggered by passing `host_addr == new_addr` or an unmapped/mismatched `host_addr`), execution jumps to `out:` with `rc = GNTST_general_error` (`!= 0`), and line 320 executes `put_page_from_l1e(nl1e, currd)` BEFORE `gnttab_unmap_and_replace()` reaches `gnttab_flush_tlb(current->domain)` at `xen/common/grant_table.c:1788`.

- **What the attacker controls and what goes wrong:**
  - `S2` controls `op->handle`, `op->host_addr`, `op->new_addr`, and batch count `count` (up to `32` per flush in `gnttab_unmap_and_replace()`, `xen/common/grant_table.c:274,1774`), pointing `op->new_addr` at an active writable grant PTE mapping a page `P` owned by a foreign PV64 domain `S1`, and passing an `op->host_addr` that fails validation (e.g., `op->host_addr == op->new_addr` or an unmapped VA) as op `0` followed by 31 additional batch entries.
  - Quoted code (`xen/arch/x86/pv/grant_table.c:254-265,317-323`):
    ```c
            if ( new_addr && !steal_linear_address(new_addr, &nl1e) )
                goto out;

            pl1e = map_guest_l1e(addr, &gl1mfn);

            if ( !pl1e )
                goto out;
    ...
     out:
        /* If there was an error, we are still responsible for the stolen pte. */
        if ( rc )
            put_page_from_l1e(nl1e, currd);

        return rc;
    ```
  - Quoted caller batching (`xen/common/grant_table.c:1777-1792`):
    ```c
            for ( i = 0; i < c; i++ )
            {
                if ( unlikely(__copy_from_guest(&op, uop, 1)) )
                    goto fault;
                unmap_and_replace(&op, &common[i]);
                ++partial_done;
                if ( unlikely(__copy_field_to_guest(uop, &op, status)) )
                    goto fault;
                guest_handle_add_offset(uop, 1);
            }

            gnttab_flush_tlb(current->domain);

            for ( i = 0; i < partial_done; i++ )
                unmap_common_complete(&common[i]);
    ```
  - Consequences:
    - `shown`: `replace_grant_pv_mapping()` drops `put_page_and_type(P)` via `put_page_from_l1e(nl1e, currd)` at `:320` immediately inside the batch loop, before `gnttab_flush_tlb(current->domain)` runs at `xen/common/grant_table.c:1788` (after up to 31 remaining ops of `GNTTAB_UNMAP_BATCH_SIZE = 32` execute).
    - `shown`: Contrary to the earlier tracker dismissal (`verification/adversarial-review/fourth-pass/w2-1-xen-mm-gnttab-result.json:124`), `page->tlbflush_timestamp` set in `_put_page_type()` (`xen/arch/x86/mm.c:2857`) does NOT flush `currd`'s CPUs when a foreign PV owner `S1` retypes `P`, because `_get_page_type()` (`xen/arch/x86/mm.c:3050`) copies only `S1->dirty_cpumask` (whereas `free_heap_pages()` / `alloc_heap_pages()` flushes `cpu_online_map`).
    - `shown`: Because `gnttab_unmap_and_replace()` does call `gnttab_flush_tlb(current->domain)` at `:1788` (and `:1803`) before returning to guest mode, exploiting the pre-flush window requires a sibling vCPU of `S2` (`max_vcpus >= 2`) running concurrently on another pCPU while the calling vCPU processes the remaining batch entries.
    - `inferred`: In a multi-vCPU PV64 domain `S2` colluding with PV64 domain `S1`, during the window between `:320` (op 0) and `common/grant_table.c:1788` (after op 31), `S1` can promote `P` to `PGT_l1_page_table` (flushing only `S1->dirty_cpumask`) and `S2`'s sibling vCPU can write unvalidated PTEs into `P` via its stale writable TLB entry before `gnttab_flush_tlb(S2)` executes.

- **Preconditions under Qubes defaults:**
  - Same two-PV64-domain collusion preconditions as `LEAD X44-0094-01`, PLUS `S2` must have `>= 2` vCPUs so a sibling vCPU can execute guest writes during the batch-loop window before `gnttab_unmap_and_replace:1788` flushes `S2->dirty_cpumask`.
  - Under Qubes OS defaults, `tools/libs/light/libxl_dm.c:2085` configures PV64 Linux stubdomains with `dm_config->b_info.max_vcpus = 1`, which prevents a single-vCPU stubdomain from executing guest instructions before line 1788 completes. Multi-vCPU PV64 guests exist only if an administrator explicitly creates PV-mode qubes (`virt_mode = pv`, non-default) or raises stubdomain vCPUs.
  - What could not be established: whether any Qubes configuration or user workload creates multi-vCPU PV64 stubdomains (default libxl hardcodes `max_vcpus = 1`).

- **Decisive observation for a lab test:**
  - With a 2-vCPU PV64 domain `S2` (vCPU 0 on pCPU 1, vCPU 1 on pCPU 2) and PV64 domain `S1` (on pCPU 0), have `S2` vCPU 1 cache a writable TLB entry for `S1`'s granted page `P` at `new_addr`, then have `S2` vCPU 0 issue a 32-op `GNTTABOP_unmap_and_replace` batch whose op 0 steals `new_addr` and fails on `host_addr`, while ops 1..31 stall in the loop. Observe that before `gnttab_flush_tlb()` runs at `:1788`, `S1` succeeds in `MMUEXT_PIN_L1_TABLE` on `P` and `S2` vCPU 1's write to `new_addr` modifies `P` after `P` is validated as `PGT_l1_page_table`.

- **Duplicate search:**
  - `git log -L 310,323:xen/arch/x86/pv/grant_table.c` in newest upstream (`dev-qubes` 4.23-unstable, `/srv/qubes-lab/repos/xen` on `aws`): unchanged since `0bf001d21b` ("x86/mm: split out pv grant table code"); unfixed in `HEAD`.
  - `xsa-history.tsv`: only `XSA-402` touched `xen/arch/x86/pv/grant_table.c`.
  - Tracker grep (`/srv/qubes-lab/tracker` on `aws`): previously mentioned in `verification/adversarial-review/fourth-pass/w2-1-xen-mm-gnttab-result.json:124` under `audited_clean_or_ruled_out` with the erroneous rationale `"mitigated for PV by page->tlbflush_timestamp in free_heap_pages and _put_page_type"` (which holds for heap freeing via `cpu_online_map`, and for same-domain type changes, but fails for cross-domain PV type changes where `_get_page_type()` flushes only `page_get_owner(page)->dirty_cpumask`). Never filed as a finding/advisory.

- **Other tree (`r43`):**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/pv/grant_table.c:316-322`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/pv/grant_table.c:replace_grant_pv_mapping -k 10`:
    - `create_grant_pv_mapping` (`pv/grant_table.c:37-126`, score `0.9005`): stronger single-vCPU variant with no subsequent TLB flush at all (`LEAD X44-0094-01`).
    - `replace_grant_p2m_mapping` (`hvm/grant_table.c:37-65`, score `0.8648`): rejects `new_addr != 0` at `:45`; not affected.
    - `put_page_from_l1e` (`arch/x86/mm.c:1190-1240`, score `0.7770`) and `__do_update_va_mapping` (`arch/x86/mm.c:4470-4569`, score `0.7436`): `__do_update_va_mapping` -> `mod_l1_entry` calls `put_page_from_l1e` at `:2255` before the optional guest-requested TLB flush at `:4525-4566` (or with no flush at all when `flags == UVMF_NONE`); same root pattern in `put_page_from_l1e`.
  - `xenidx.py query --tree r44 "overwrite PV L1 page table entry and drop page reference with put_page_from_l1e without flushing TLB" -k 15`: same variants as in `LEAD X44-0094-01` (`mod_l1_entry:2255`, `demote_l1_table:1856`, `ptwr_emulated_update:212`).

- **Optional features, modes, and parameters:**
  - Stubdomain `max_vcpus`: libxl default is `1` (`tools/libs/light/libxl_dm.c:2085`); guest cannot change it. Multi-vCPU PV64 guests require non-default `virt_mode = pv` (`qubes-core-admin/qubes/vm/qubesvm.py:899-903`, default `vcpus = 2` for normal VMs, but normal VMs default to `pvh` or `hvm`, not `pv`).
  - `CONFIG_XSM` (`xen/.config`): off by default; guest cannot change it.
  - `CONFIG_DEBUG` (`xen/.config`): off by default; guest cannot change it.

- **Ratings:**
  - `defect: high` — Violates the grant-unmap ordering invariant (dropping a foreign PV page's `PGT_writable_page` type reference before `gnttab_flush_tlb()` runs) and enables cross-domain stale writable TLB retention across PV page-table validation.
  - `trigger under Qubes defaults: low` — Unlike `LEAD X44-0094-01`, `gnttab_unmap_and_replace()` flushes `current->domain->dirty_cpumask` before returning to guest mode, so exploiting the pre-flush window requires `>= 2` vCPUs in the calling PV64 domain; default Qubes PV64 stubdomains have `max_vcpus = 1` (`libxl_dm.c:2085`) and PV AppVMs are non-default.

---

## LEAD X44-0094-03 | xen/arch/x86/pv/grant_table.c:227 | Guest-reachable ASSERT_UNREACHABLE in replace_grant_pv_mapping on misaligned host_addr

- **Path from attacker to the line:**
  1. Untrusted PV64 domain (e.g., a single PV64 Linux stubdomain) first maps any grant (including a self-grant of its own RAM page) with `GNTTABOP_map_grant_ref` setting `flags = GNTMAP_host_map | GNTMAP_contains_pte` and an 8-byte-aligned L1 PTE machine address, obtaining a valid `handle` with `GNTMAP_contains_pte` stored in `map->flags` (`xen/common/grant_table.c:1329`).
  2. The same PV64 domain calls `HYPERVISOR_grant_table_op(GNTTABOP_unmap_grant_ref, uop, 1)` (or `GNTTABOP_unmap_and_replace` with `new_addr = 0`) supplying that `handle` and a misaligned non-zero `op->host_addr` (e.g., `op->host_addr = 1`).
  3. `do_grant_table_op()` (`xen/common/grant_table.c:3739-3753`) -> `gnttab_unmap_grant_ref()` (`:1716`) -> `unmap_grant_ref()` (`:1680-1695`, sets `common->host_addr = op->host_addr` directly from guest input at `:1684`) -> `unmap_common()` (`:1524-1528`, calls `replace_grant_host_mapping(op->host_addr, op->mfn, op->new_addr, flags)` with `flags = map->flags` containing `GNTMAP_contains_pte`).
  4. `replace_grant_host_mapping()` (`xen/arch/x86/include/asm/grant_table.h:32`) -> `replace_grant_pv_mapping()` (`xen/arch/x86/pv/grant_table.c:218-229`) hits `!IS_ALIGNED(addr, sizeof(nl1e))` (`:225`) and executes `ASSERT_UNREACHABLE();` at `:227`. (Similarly, on `CONFIG_PV32=y` builds, a 32-bit PV guest passing `op->host_addr` with non-zero upper 32 bits without `GNTMAP_contains_pte` executes `ASSERT_UNREACHABLE();` at `:245`.)

- **What the attacker controls and what goes wrong:**
  - The PV caller directly controls `op->host_addr` passed to `GNTTABOP_unmap_grant_ref` and `GNTTABOP_unmap_and_replace`. The comment at `xen/arch/x86/pv/grant_table.c:210-212` falsely assumes `"addr comes from Xen's active_entry tracking, and was used successfully to create a grant"`; in reality, neither `struct active_grant_entry` nor `struct grant_mapping` stores `host_addr`, and `unmap_grant_ref()` (`xen/common/grant_table.c:1684`) / `unmap_and_replace()` (`:1750`) copy `op->host_addr` directly from guest input without alignment or 32-bit range validation.
  - Quoted code (`xen/arch/x86/pv/grant_table.c:210-229,241-252`):
    ```c
        /*
         * addr comes from Xen's active_entry tracking, and was used successfully
         * to create a grant.
         *
         * The meaning of addr depends on GNTMAP_contains_pte.  It is either a
         * machine address of an L1e the guest has nominated to be altered, or a
         * linear address we need to look up the appropriate L1e for.
         */
        if ( flags & GNTMAP_contains_pte )
        {
            /* Replace not available in this addressing mode. */
            if ( new_addr )
                goto out;

            /* Sanity check that we won't clobber the pagetable. */
            if ( !IS_ALIGNED(addr, sizeof(nl1e)) )
            {
                ASSERT_UNREACHABLE();
                goto out;
            }
    ...
        else
        {
            if ( is_pv_32bit_domain(currd) )
            {
                if ( addr != (uint32_t)addr )
                {
                    ASSERT_UNREACHABLE();
                    goto out;
                }
    ```
  - Consequences:
    - `shown`: On debug builds (`CONFIG_DEBUG=y`, `#ifndef NDEBUG`), `ASSERT_UNREACHABLE()` expands to `assert_failed("unreachable")` (`xen/include/xen/bug.h:143`), immediately panicking the host hypervisor (host DoS) from a single unprivileged PV64 guest (including a single PV64 stubdomain using only a self-grant). On `CONFIG_PV32=y` + `CONFIG_DEBUG=y`, `:245` is likewise a 1-hypercall host crash from any PV32 guest.
    - `shown`: On release builds (`NDEBUG`, Qubes default `# CONFIG_DEBUG is not set`), `ASSERT_UNREACHABLE()` expands to `do { } while (0)` (`xen/include/xen/bug.h:146`), and `:228` (and `:246`) cleanly execute `goto out;` returning `GNTST_general_error`, so release builds do not crash or corrupt page tables.

- **Preconditions under Qubes defaults:**
  - Any single PV64 guest (such as a PV64 Linux stubdomain) can reach line 227 with no collaboration and no XSM restriction (`CONFIG_XSM=n`).
  - However, host crash requires a debug hypervisor (`CONFIG_DEBUG=y`), whereas Qubes OS ships a release hypervisor (`# CONFIG_DEBUG is not set` in `xen/.config`). Line 245 additionally requires `CONFIG_PV32=y` (`# CONFIG_PV32 is not set` in Qubes `xen/.config`).
  - What could not be established: none — all config options and macro expansions were verified directly in `xen/.config` and `xen/include/xen/bug.h:140-147`.

- **Decisive observation for a lab test:**
  - On a `CONFIG_DEBUG=y` Xen build, from a PV64 domain, map a self-granted page with `GNTMAP_host_map | GNTMAP_contains_pte` using a valid aligned L1 PTE machine address, then invoke `GNTTABOP_unmap_grant_ref` with the returned handle and `host_addr = 1`. Observe Xen panic with `Assertion 'unreachable' failed at arch/x86/pv/grant_table.c:227`. On a Qubes release build (`NDEBUG`), observe the hypercall return `status = GNTST_general_error` (`-1`) without crashing.

- **Duplicate search:**
  - `git log -L 210,255:xen/arch/x86/pv/grant_table.c` in newest upstream (`dev-qubes` 4.23-unstable, `/srv/qubes-lab/repos/xen` on `aws`): introduced in `0bf001d21b` ("x86/mm: split out pv grant table code") and only touched by `b13d5a4567` (`get_page_from_mfn` return type); both `ASSERT_UNREACHABLE()` lines and the erroneous comment remain unfixed in `HEAD`.
  - `xsa-history.tsv`: only `XSA-402` touched `xen/arch/x86/pv/grant_table.c`.
  - Tracker grep (`/srv/qubes-lab/tracker` on `aws`): not reported.

- **Other tree (`r43`):**
  - Identical code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/pv/grant_table.c:224-228` and `:242-246`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/pv/grant_table.c:replace_grant_pv_mapping -k 10`:
    - `create_grant_pv_mapping` (`pv/grant_table.c:58-63,76-77`): properly handles misaligned `addr` and non-32-bit PV32 `addr` with `gdprintk` / `goto out` and no `ASSERT_UNREACHABLE()`.
    - `replace_grant_p2m_mapping` (`hvm/grant_table.c:37-65`): rejects `GNTMAP_contains_pte` at `:45` and shifts `addr >> PAGE_SHIFT` without any `ASSERT_UNREACHABLE()`.
  - `xenidx.py query --tree r44 "ASSERT_UNREACHABLE when guest-supplied address is misaligned or out of range" -k 15`: checked returned hits (`mm/shadow/none.c`, `apei-io.c`, `hpet.c`, `vpci/msix.c`, `traps.c`, `emul-priv-op.c`); none share the `replace_grant_pv_mapping` false-tracking pattern. (The one other `ASSERT_UNREACHABLE()` in `pv/grant_table.c` is at `:245` inside the same function and is covered by this lead.)

- **Optional features, modes, and parameters:**
  - `CONFIG_DEBUG`: Qubes default is **off** (`# CONFIG_DEBUG is not set` in `xen/.config`, per `qubes-vmm-xen` spec release build). Guest cannot change it.
  - `CONFIG_PV32`: Qubes default is **off** (`# CONFIG_PV32 is not set` in `xen/.config`). Guest cannot change it.
  - PV64 Linux stubdomains (`LIBXL_DOMAIN_TYPE_PV`): Qubes default is **enabled** for every HVM qube (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `libxl_dm.c:2070`). Guest cannot change it.

- **Ratings:**
  - `defect: high` — Unconditional guest-triggerable `ASSERT_UNREACHABLE()` caused by a false invariant comment (`addr` is direct guest input, not Xen-tracked state), yielding a trivial 1-hypercall host panic on any debug Xen build.
  - `trigger under Qubes defaults: low` — Qubes ships Xen built with `# CONFIG_DEBUG is not set` (`NDEBUG`), where `ASSERT_UNREACHABLE()` compiles out and the code falls through safely to `goto out` returning `GNTST_general_error`; `:245` is additionally disabled by `# CONFIG_PV32 is not set`.
