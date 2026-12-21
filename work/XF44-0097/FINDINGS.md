# Findings — X44-0097 (`xen/common/grant_table.c:1408-2590`, tree `r44`)

## LEAD X44-0097-01 | xen/common/grant_table.c:1469 | Double read of unlocked map->ref in unmap_common() can pass an unvalidated or mismatched op->ref to unmap_common_complete()

### Path from attacker to line
- HVM/PVH qube (including driver domains): hypercall `__HYPERVISOR_grant_table_op` (`GNTTABOP_unmap_grant_ref`) -> `xen/include/hypercall-defs.c:253` -> `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:41,52,61,63`) -> `do_grant_table_op()` (`xen/common/grant_table.c:3703,3739,3746`) -> `gnttab_unmap_grant_ref()` (`xen/common/grant_table.c:1700,1716`) -> `unmap_grant_ref()` (`xen/common/grant_table.c:1680,1694`) -> `unmap_common()` (`xen/common/grant_table.c:1410,1469-1470`) -> `unmap_common_complete()` (`xen/common/grant_table.c:1607,1628`).
- PV64 stub domain: hypercall `__HYPERVISOR_grant_table_op` (`GNTTABOP_unmap_grant_ref` or `GNTTABOP_unmap_and_replace`) -> `xen/include/hypercall-defs.c:253` -> `do_grant_table_op()` (`xen/common/grant_table.c:3739-3768`) -> `gnttab_unmap_grant_ref()` (`1700`) or `gnttab_unmap_and_replace()` (`1765`) -> `unmap_grant_ref()` (`1680`) or `unmap_and_replace()` (`1746`) -> `unmap_common()` (`1410,1469-1470`) -> `unmap_common_complete()` (`1607,1628`).

### What the attacker controls and what goes wrong
An untrusted multi-vCPU domain `ld` controls `op->handle` and can race a concurrent unmap/remap of the same maptrack handle on another vCPU (including using self-grants where `rd == ld`, allowed by `xsm_grant_mapref`/`xsm_grant_unmapref` `XSM_HOOK`). While `map->ref` is unlocked (neither `lgt->maptrack_lock` nor `act->lock` is held), `put_maptrack_handle()` writes `MAPTRACK_TAIL` (`~0u`) or a freelist index into `map->ref` (`grant_table.c:617,628`), and `map_grant_ref()` writes a new grant reference into `map->ref` (`1327`).

In `unmap_common()` (`xen/common/grant_table.c:1468-1510`):
```c
    op->rd = rd;
    op->ref = map->ref;
    ref = map->ref;
    ...
    smp_rmb();
    if ( unlikely(ref >= nr_grant_entries(rgt)) )
    {
        ...
        rc = GNTST_bad_handle;
        flags = 0;
        goto unlock_out;
    }

    block_speculation();

    act = active_entry_acquire(rgt, ref);
    ...
    flags = read_atomic(&map->flags);
    smp_rmb();
    if ( unlikely(!flags) || unlikely(map->domid != dom) ||
         unlikely(map->ref != ref) )
    {
        ...
        rc = GNTST_bad_handle;
        goto act_release_out;
    }
```

And in `unmap_common_complete()` (`xen/common/grant_table.c:1628-1671`):
```c
    act = active_entry_acquire(rgt, op->ref);
    ...
    pg = !is_iomem_page(act->mfn) ? mfn_to_page(op->mfn) : NULL;
    ...
        ASSERT(act->pin & (GNTPIN_hstw_mask | GNTPIN_hstr_mask));
        if ( op->done & GNTMAP_readonly )
            act->pin -= GNTPIN_hstr_inc;
        else
            act->pin -= GNTPIN_hstw_inc;
```

Xen builds with `-fno-strict-aliasing` (`Config.mk:177`), and neither load uses `read_atomic()`. Because `op->ref` and `map->ref` are both `grant_ref_t` (`uint32_t`) accessed via pointers without `restrict`, storing to `op->ref` at line 1469 can alias `map->ref`, permitting (or forcing, when aliasing cannot be disproved) two separate memory loads of `map->ref`. If `map->ref` changes between line 1469 (`op->ref` captures stale/freelist value `R1`, e.g. `MAPTRACK_TAIL == 0xffffffff` or another ref) and line 1470 (`ref` captures new valid ref `R2` for the same `dom`), `ref` passes both `ref >= nr_grant_entries(rgt)` (1480) and `map->ref != ref` (1505), `op->done` is set non-zero, and `op->ref` remains `R1`.

Consequences when two loads are emitted:
- `shown`: `unmap_common_complete()` at line 1628 passes the unvalidated `op->ref` directly to `active_entry_acquire(rgt, op->ref)` without a bounds check. If `op->ref` captured `MAPTRACK_TAIL` (`0xffffffff`) or an out-of-range value, `_active_entry(rgt, op->ref)` indexes `rgt->active[op->ref / ACGNT_PER_PAGE]` far out of bounds, causing a hypervisor page fault (host crash) or arbitrary memory access on `spin_lock(&act->lock)`.
- `shown`: If `op->ref` captured a different valid reference `R1 != R2`, `unmap_common_complete()` acquires `act(R1)`, checks `is_iomem_page(act(R1)->mfn)` against `R2`'s `op->mfn`, decrements `act(R1)->pin` (silently underflowing into adjacent 8-bit pin counters in release builds because `ASSERT` at lines 1647 and 1664 is compiled out under `# CONFIG_DEBUG is not set`), clears `R1`'s `GTF_reading`/`GTF_writing` status while `R1` is still mapped, and leaks `R2`'s pin count.
- `inferred`: Underflowing `act(R1)->pin` or clearing `GTF_reading`/`GTF_writing` prematurely while `R1` remains mapped can corrupt grant pin accounting and allow the granter to reuse a still-mapped frame.

### Preconditions under Qubes defaults and unknowns
- Domain type: Any HVM or PVH qube (including driver domains) or PV64 stub domain with `>= 2` vCPUs.
- Config / XSM: `CONFIG_GRANT_TABLE=y`, `CONFIG_XSM` is not set (`xsm_grant_unmapref` is `XSM_HOOK`, always allowed), `CONFIG_DEBUG` is not set.
- What could not be established from source alone: `meta/r44/build/dwarf-functions.tsv` shows `unmap_common` is compiled `inline` in the Fedora 41 GCC 14.3.1 release build (`xen-syms`). Because `common[]` is a local stack array in `gnttab_unmap_grant_ref`/`gnttab_unmap_and_replace` and `unmap_common_complete` is `static`, GCC 14's points-to analysis may coalesce the two reads of `map->ref` into one register load in this specific build, or may emit two loads if `common` is treated as escaping or spilled.

### Decisive observation for a lab test
Disassemble `gnttab_unmap_grant_ref` and `gnttab_unmap_and_replace` in the shipped Qubes `xen-syms` (`r44` and `r43`) around the inlined `unmap_common` block (`op->rd = rd; op->ref = map->ref; ref = map->ref;`): check whether the compiler emits two distinct memory loads from `map->ref` (offset 0 of `struct grant_mapping`) or a single load copied into both `op->ref` and `ref`. If two loads are emitted, racing concurrent `GNTTABOP_map_grant_ref` and `GNTTABOP_unmap_grant_ref` calls on the same handle across two vCPUs should observe a hypervisor crash at `unmap_common_complete` (`active_entry_acquire`) or corrupted `act->pin` / leaked active grants.

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present at `xen/common/grant_table.c:1482-1483` (`op->ref = map->ref; ref = map->ref;`). Introduced by `a62776332c` ("grant_table: harden bound accesses", 2019-07-31) on top of XSA-218 (`b7f6cbb9d4`) and XSA-224 (`11fc7ccb72`).
- `xsa-history.tsv`: XSA-218 and XSA-224 fixed maptrack/unmap races here; no later XSA addressed the double read introduced by `a62776332c`.
- Tracker grep (`/srv/qubes-lab/tracker`): `EXP-U67/covered-clean.md:74` marked `unmap_common` clean; `EXP-U68-ver/SUMMARY.md:45-51` only noted the separate PV IOMMU `op->done` error path (`EXP-U68-H1`). Not previously reported.

### Comparison with r43
Identical bug present in `r43` at `xen/common/grant_table.c:1467-1468` (`op->ref = map->ref; ref = map->ref;`) and `1626` (`unmap_common_complete`).

### Variants checked
- `xenidx.py similar r44:xen/common/grant_table.c:unmap_common`: checked `map_grant_ref` (1075 reads local copy `op->ref`, not shared `map->ref`), `gnttab_release_mappings` (3933 single-threaded domain teardown after vCPUs are paused, reads `ref = map->ref` once), `unmap_common_complete`, `unmap_grant_ref`, `unmap_and_replace`, `gnttab_unmap_grant_ref`, `gnttab_unmap_and_replace`. No sibling double-fetch of `map->ref`.
- `xenidx.py query --tree r44 "reading unlocked shared struct field twice before bounds check and saving earlier copy"`: checked `shared_entry_header` (324-343) and top VMX/spinlock hits; no other copy of this pattern in `grant_table.c`.

### Optional features / parameters and Qubes defaults
- Multi-vCPU qube (`vcpus >= 2`): Qubes default is `2` vCPUs (`qubes-core-admin/qubes/vm/qubesvm.py:903`: `default=default_with_template("vcpus", 2, active=False)`). Guest cannot change `vcpus`.
- Compiler optimization / inlining: Fedora 41 GCC 14.3.1 release build (`xen/.config`, `-fno-strict-aliasing` in `Config.mk:177`); guest cannot change it.

### Ratings
- `defect: high` — clear C double-fetch of unlocked concurrently mutated `map->ref` under `-fno-strict-aliasing` leading directly to an unchecked active-table index and `act->pin` corruption in `unmap_common_complete()`.
- `trigger under Qubes defaults: unknown` — hypercall path and `vcpus=2` are enabled by default for every HVM/PVH qube, but actual triggerability on shipped Qubes binaries depends on whether GCC 14.3.1 emits two loads after inlining `unmap_common`.

---

## LEAD X44-0097-02 | xen/common/grant_table.c:1880 | Concurrent GNTTABOP_set_version(1) on translated domain hits BUG_ON(page_get_owner(pg) != d) after partial status-frame teardown

### Path from attacker to line
- HVM/PVH qube (including driver domains) when grant table v2 is enabled: hypercall `__HYPERVISOR_grant_table_op` (`GNTTABOP_set_version`, `version = 1`) -> `xen/include/hypercall-defs.c:253` -> `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:41,48,61,63`) -> `do_grant_table_op()` (`xen/common/grant_table.c:3703,3815-3817`) -> `gnttab_set_version()` (`xen/common/grant_table.c:3221,3241,3335-3337`) -> `gnttab_unpopulate_status_frames()` (`xen/common/grant_table.c:1846,1880`).

### What the attacker controls and what goes wrong
In a translated (`paging_mode_translate(d)`, i.e. HVM/PVH) domain with `gt->max_version >= 2` and `>= 2` vCPUs, the guest switches to grant table v2, grows its grant table to `>= 9` shared frames (`nr_status_frames(gt) >= 2`, e.g. via `GNTTABOP_setup_table` or `XENMEM_add_to_physmap`), maps status frame 1 (`XENMAPIDX_grant_table_status | 1`), and holds an extra page reference on status frame 1 (for example via a self-grant in reserved entry `ref < 8`, which `gnttab_set_version()` skips at line 3254, or via another guest-reachable `get_page()` holder such as `VCPUOP_register_vcpu_info` or `EVTCHNOP_init_control`). The guest then invokes `GNTTABOP_set_version(1)` concurrently on two vCPUs.

In `gnttab_unpopulate_status_frames()` (`xen/common/grant_table.c:1853-1904`):
```c
    for ( i = 0; i < nr_status_frames(gt); i++ )
    {
        struct page_info *pg = virt_to_page(gt->status[i]);
        gfn_t gfn = gnttab_get_frame_gfn(gt, true, i);

        if ( paging_mode_translate(d) )
        {
            int rc = gfn_eq(gfn, INVALID_GFN)
                     ? 0
                     : guest_physmap_remove_page(d, gfn, page_to_mfn(pg), 0);

            if ( rc )
            {
                ...
                domain_crash(d);
                return rc;
            }
        }

        BUG_ON(page_get_owner(pg) != d);
        put_page_alloc_ref(pg);

        if ( pg->count_info & ~PGC_xen_heap )
        {
            if ( paging_mode_translate(d) )
            {
                ...
                domain_crash(d);
            }
            else
            {
                if ( get_page(pg, d) )
                    set_bit(_PGC_allocated, &pg->count_info);
                while ( i-- )
                    share_xen_page_with_guest(virt_to_page(gt->status[i]),
                                              d, SHARE_rw);
            }
            return -EBUSY;
        }

        page_set_owner(pg, NULL);
    }
```

And in `gnttab_set_version()` (`xen/common/grant_table.c:3241,3335-3337,3370`):
```c
    grant_write_lock(gt);
    ...
    if ( op.version < 2 && gt->gt_version == 2 &&
         (res = gnttab_unpopulate_status_frames(currd, gt)) != 0 )
        goto out_unlock;
    ...
 out_unlock:
    grant_write_unlock(gt);
```

When vCPU 0 runs `gnttab_unpopulate_status_frames()` while vCPU 1 is already queued on `grant_write_lock(gt)` at line 3241:
1. On `i = 0`, `put_page_alloc_ref(pg0)` drops the reference count to 0 and line 1903 executes `page_set_owner(pg0, NULL)`.
2. On `i = 1`, `pg1->count_info & ~PGC_xen_heap` is non-zero (or `guest_physmap_remove_page()` fails at line 1870). Because `paging_mode_translate(d)` is true, lines 1885-1891 call `domain_crash(d)` (which calls `domain_shutdown(d, SHUTDOWN_crash)` -> `vcpu_pause_nosync()` asynchronously, without waiting for vCPU 1), skip restoring `page_set_owner(pg0, d)` (unlike the PV `else` branch at lines 1892-1899), and return `-EBUSY` with `gt->gt_version == 2` and `gt->nr_status_frames >= 2` unchanged.
3. vCPU 0 releases `grant_write_unlock(gt)` (3370). vCPU 1 immediately acquires `grant_write_lock(gt)` (3241) — `gnttab_set_version()` never checks `currd->is_shutting_down` or `currd->is_dying` — and enters `gnttab_unpopulate_status_frames()` (3336).
4. On `i = 0`, `page_get_owner(pg0)` is `NULL != d`, triggering `BUG_ON(page_get_owner(pg) != d)` at line 1880.

Consequences:
- `shown`: Unconditional `BUG_ON()` fires in release builds (`CONFIG_DEBUG` off), panicking the Xen hypervisor and crashing the entire host.

### Preconditions under Qubes defaults and unknowns
- Domain type: Any HVM or PVH qube with `>= 2` vCPUs (`paging_mode_translate(d)` true).
- Config / XSM: Requires grant table v2 enabled (`gt->max_version >= 2`), which requires Xen booted with `gnttab=max-ver:2`. Under Qubes OS defaults, grant table v2 is **disabled** by patch `1015-gnttab-disable-grant-tables-v2-by-default.patch`. `CONFIG_XSM` is not set (no XSM restriction on `GNTTABOP_set_version`).
- Unknowns: None; every step is statically verified in the r44 tree.

### Decisive observation for a lab test
On a Xen host booted with `gnttab=max-ver:2` (or upstream Xen where v2 is default), an HVM/PVH guest with 2 vCPUs sets grant version 2, expands its grant table to 9 frames (`nr_status_frames == 2`), maps and holds an extra reference on status frame 1 (e.g. via reserved grant ref 0 or `VCPUOP_register_vcpu_info`), and issues concurrent `GNTTABOP_set_version(1)` hypercalls from both vCPUs: observe Xen serial console reporting `Wrong page state ... of status frame 1` followed immediately by `Xen BUG at common/grant_table.c:1880` (`page_get_owner(pg) != d`).

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present identically at `xen/common/grant_table.c:1893` (`BUG_ON(page_get_owner(pg) != d)`) and `1916` (`page_set_owner(pg, NULL)`). Introduced by `38bfcc165d` ("gnttab: don't blindly free status pages upon version change", part of XSA-255, 2018-02-27); later touched by `1b78d4c636` (XSA-379) and `eff88c4d35`, neither of which moved `page_set_owner(pg, NULL)` to the second loop or added a dying/shutting-down guard after `grant_write_lock(gt)`.
- `xsa-history.tsv`: XSA-255 (`38bfcc165d`) and XSA-379 (`1b78d4c636`) touched this function; this crash is an incomplete-fix gap in XSA-255.
- Tracker grep (`/srv/qubes-lab/tracker`): `EXP-U67/covered-clean.md:75` marked `gnttab_unpopulate_status_frames` clean. Not previously reported.

### Comparison with r43
Identical bug present in `r43` at `xen/common/grant_table.c:1879` (`BUG_ON(page_get_owner(pg) != d)`) and `1902` (`page_set_owner(pg, NULL)`).

### Variants checked
- `xenidx.py similar r44:xen/common/grant_table.c:gnttab_unpopulate_status_frames`: checked `gnttab_populate_status_frames` (1811-1843, rolls back all allocations on error before sharing), `gnttab_get_status_frames`, `gnttab_get_status_frame_mfn`, `gnttab_map_frame_begin` (4317-4355). None have partial `page_set_owner(pg, NULL)` rollback gaps.
- `xenidx.py query --tree r44 "domain_crash after clearing page owner without rollback allowing concurrent vCPU to hit BUG_ON"` plus grep for `BUG_ON(page_get_owner` and `page_set_owner(.*NULL)` across `r44/xen/`: checked `xen/arch/x86/mm/p2m-pod.c:167,385,397` (protected by `pod_lock` and pages removed from cache before clearing owner), `xen/common/page_alloc.c:969,1531`, `xen/arch/x86/mm.c:4444` (`steal_page` removes page from `page_list` after zeroing count), and `arch_domain_soft_reset` (single-threaded domain soft reset). No other variant found.

### Optional features / parameters and Qubes defaults
- Grant table v2 (`opt_gnttab_max_version` / `gnttab=max-ver:2`): Qubes default is `1` (v2 disabled), set by `qubes-vmm-xen` `Patch1015: 1015-gnttab-disable-grant-tables-v2-by-default.patch` (`xen/common/grant_table.c:186` `#define GNTTAB_MAX_VERSION 1`), propagated via `xen/common/sysctl.c:280-282` (`cap_gnttab_v2`) to `tools/libs/light/libxl_create.c:471-478` (`b_info->max_grant_version = 1`). Guest cannot change it. (On upstream Xen without Patch 1015, default is `2`.)
- `vcpus >= 2`: Qubes default is `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`). Guest cannot change it.
- `gnttab_max_frames >= 9`: Qubes default is `2048` (`qubes-vmm-xen/xen.spec.in:773,783`); Xen default is `64` (`xen/common/grant_table.c:108`). Guest cannot change it.

### Ratings
- `defect: high` — deterministic release-build `BUG_ON()` host crash reachable by a single unprivileged HVM/PVH domain with 2 vCPUs whenever grant table v2 is enabled (incomplete XSA-255 fix; directly affects upstream Xen defaults).
- `trigger under Qubes defaults: low` — blocked under Qubes OS defaults because Patch 1015 disables grant table v2 (`opt_gnttab_max_version = 1`); only reachable on Qubes if an administrator explicitly boots Xen with `gnttab=max-ver:2`.

---

## LEAD X44-0097-03 | xen/common/grant_table.c:1450 | unmap_common() returns without setting op->status on domain_crash(ld) path, copying two uninitialized stack bytes to guest memory

### Path from attacker to line
- PV64 stub domain (only PV domains can establish IOMEM grant mappings that omit a page reference on `rd`, via `map_grant_ref()` at `grant_table.c:1157-1191`): hypercall `__HYPERVISOR_grant_table_op` (`GNTTABOP_unmap_grant_ref` or `GNTTABOP_unmap_and_replace`) -> `xen/include/hypercall-defs.c:253` -> `do_grant_table_op()` (`xen/common/grant_table.c:3739-3768`) -> `gnttab_unmap_grant_ref()` (`1700,1705,1716,1718`) or `gnttab_unmap_and_replace()` (`1765,1770,1781,1783`) -> `unmap_grant_ref()` (`1680,1694-1695`) or `unmap_and_replace()` (`1746,1760-1761`) -> `unmap_common()` (`1410,1446-1452`).

### What the attacker controls and what goes wrong
`gnttab_unmap_grant_ref()` (`1705`) and `gnttab_unmap_and_replace()` (`1770`) allocate `struct gnttab_unmap_common common[GNTTAB_UNMAP_BATCH_SIZE]` on the Xen stack without zero-initializing it. `unmap_grant_ref()` (`1689-1692`) and `unmap_and_replace()` (`1755-1758`) initialize `done`, `new_addr`/`dev_bus_addr`, `rd`, and `mfn`, but leave `common->status` uninitialized.

In `unmap_common()` (`xen/common/grant_table.c:1445-1452`):
```c
    dom = map->domid;
    if ( unlikely((rd = rcu_lock_domain_by_id(dom)) == NULL) )
    {
        /* This can happen when a grant is implicitly unmapped. */
        gdprintk(XENLOG_INFO, "Could not find domain %d\n", dom);
        domain_crash(ld); /* naughty... */
        return;
    }
```

And in `unmap_grant_ref()` (`1694-1695`, identically `unmap_and_replace()` `1760-1761`) and `gnttab_unmap_grant_ref()` (`1716-1718`):
```c
    unmap_common(common);
    op->status = common->status;
```
```c
    unmap_grant_ref(&op, &common[i]);
    ++partial_done;
    if ( unlikely(__copy_field_to_guest(uop, &op, status)) )
        goto fault;
```

Because `unmap_common()` returns at line 1451 without assigning `op->status` (e.g. `GNTST_bad_domain`), and `domain_crash(ld)` pauses `ld`'s vCPUs asynchronously rather than aborting the current hypercall mid-function, `op->status = common->status` reads 2 uninitialized bytes from Xen's stack on the first batch and `__copy_field_to_guest(uop, &op, status)` writes them into `ld`'s guest memory before the hypercall exits.

Consequences:
- `shown`: 2 bytes of uninitialized Xen hypervisor stack memory (`common[i].status`) are copied to guest RAM on the `rcu_lock_domain_by_id(dom) == NULL` path.
- `inferred`: Because `domain_crash(ld)` immediately marks `ld` crashed before returning to `ld`, reading those 2 bytes requires another domain that holds a mapping of `ld`'s `uop` guest page.

### Preconditions under Qubes defaults and unknowns
- Reaching `rcu_lock_domain_by_id(dom) == NULL` with `map->flags != 0` requires `ld` to hold an active maptrack entry for a domain `rd` that was destroyed and removed from `domain_hash` while the mapping remained live. Normal RAM grants hold a `get_page()` reference keeping `rd` alive until unmapped; only an IOMEM grant (`map_grant_ref:1157-1191`) omits a page reference on `rd`.
- `map_grant_ref:1166` blocks IOMEM grant mappings in `paging_mode_external(ld)` (HVM/PVH), so `ld` must be a PV domain (under Qubes defaults, a PV64 stub domain), `rd` must have `iomem_access_permitted` for the granted MFN (a driver domain such as `sys-net`/`sys-usb`) and be destroyed while `ld` remains running, and a third domain must map `ld`'s `uop` page to read the 2 leaked bytes after `domain_crash(ld)`.
- Unknowns: None.

### Decisive observation for a lab test
In a PV domain `ld` holding an active IOMEM grant mapping from a domain `rd` that is subsequently destroyed while `ld` stays alive, calling `GNTTABOP_unmap_grant_ref` on that handle triggers `domain_crash(ld)` and writes 2 uninitialized bytes from `common[0].status` into `uop[0].status` (observable if another domain maps the `uop` page or under a Xen stack-poisoning/KMSAN build).

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present at `xen/common/grant_table.c:1463` (`domain_crash(ld); return;` without setting `op->status`). Present since early grant table code (`3c15d72cac`, `e26560a4b0`).
- `xsa-history.tsv`: no XSA addressed this early return.
- Tracker grep (`/srv/qubes-lab/tracker`): not previously reported.

### Comparison with r43
Identical code present in `r43` at `xen/common/grant_table.c:1448` (`unmap_common`), `1693` (`unmap_grant_ref`), and `1759` (`unmap_and_replace`).

### Variants checked
- `xenidx.py similar r44:xen/common/grant_table.c:unmap_common` and grep for `domain_crash` across `xen/common/grant_table.c`: only lines 1450, 1875, and 1890 call `domain_crash` in `grant_table.c`. Lines 1875 and 1890 return explicit error codes (`rc` and `-EBUSY`).
- `xenidx.py query --tree r44 "early return after domain_crash without initializing op->status before copying status field to guest"`: checked `unmap_and_replace` (same path into `unmap_common:1450`, covered here) and `map_grant_ref` (sets `op->status` on every return path). No other variant in `grant_table.c`.

### Optional features / parameters and Qubes defaults
- PV stub domain with IOMEM grant from a passed-through driver domain: Qubes uses PV64 stub domains for HVM qubes (`tools/libs/light/libxl_dm.c:2314`) and passes PCI devices to HVM driver domains (`sys-net`/`sys-usb`); `CONFIG_XSM` is off (`xsm_grant_mapref`/`xsm_grant_unmapref` are `XSM_HOOK`). Guest cannot change its own PV/HVM mode or `iomem_caps`.

### Ratings
- `defect: medium` — clear uninitialized stack read (2 bytes) copied to guest memory on an early-return path in `unmap_common()`.
- `trigger under Qubes defaults: low` — requires a PV stub domain to hold an IOMEM grant from a domain that is destroyed while the stub domain stays alive, crashes `ld` immediately, and requires another domain mapping `ld`'s memory to read the 2 written bytes.
