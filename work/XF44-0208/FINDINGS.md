# Chunk X44-0208 Findings

## LEAD X44-0208-01 | xen/include/xen/sched.h:693 | Unlocked `domain_tot_pages()` races `assign_pages()` `extra_pages` update, causing `ASSERT` failure or `unsigned int` underflow

### Attacker path and call chains

1. **Zeroing regular page count on target domain `d` (`d->tot_pages == d->extra_pages`):**
   - Compromised PV64 stub domain (or cooperating HVM guest itself) invokes `HYPERVISOR_memory_op(XENMEM_decrease_reservation, ...)`:
     - `xen/common/memory.c:1562` `do_memory_op()`
     - `xen/common/memory.c:1592` `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` -> permitted by `xen/include/xsm/dummy.h:243-248` for self or stubdom (`src->target == d`)
     - `xen/common/memory.c:1610` `decrease_reservation()` frees normal domheap pages, lowering `d->tot_pages` down to `d->extra_pages` (while `shared_info`/grant pages live in `xenheap_pages` and `vmx_alloc_vlapic_mapping`/ioreq pages remain in `extra_pages`, so `d` stays alive with `d->tot_pages == d->extra_pages > 0`).
2. **Concurrent `PGC_extra` page assignment on pCPU A (writer side):**
   - Compromised PV64 stub domain invokes `HYPERVISOR_dm_op(XEN_DMOP_create_ioreq_server)` (`xen/arch/x86/hvm/dm.c:334`, `xsm_dm_op(XSM_DM_PRIV)` -> permitted by `xen/include/xsm/dummy.h:712-716`), then `HYPERVISOR_memory_op(XENMEM_acquire_resource)` with `type = XENMEM_resource_ioreq_server` (and destroys/recreates the server to repeat):
     - `xen/common/memory.c:1411` `arch_acquire_resource_check(currd)` -> returns `true` for PV stubdom (`xen/arch/x86/mm/p2m-basic.c:224`)
     - `xen/common/memory.c:1437` `xsm_domain_resource_map(XSM_DM_PRIV, d)` -> permitted by `xen/include/xsm/dummy.h:779-784`
     - `xen/common/memory.c:1480` `_acquire_resource()` -> `xen/common/memory.c:1389` `acquire_ioreq_server()` -> `xen/common/memory.c:1335` `ioreq_server_get_frame()`
     - `xen/common/ioreq.c:811` `ioreq_server_alloc_pages()` -> `xen/common/ioreq.c:471,474` `ioreq_server_alloc_mfn()` -> `xen/common/ioreq.c:279` `alloc_domheap_page(s->target, MEMF_no_refcount)`
     - `xen/common/page_alloc.c:2721` sets `pg[i].count_info |= PGC_extra` -> `xen/common/page_alloc.c:2731` `assign_page()` -> `xen/common/page_alloc.c:2573` `assign_pages()`.
3. **Concurrent unlocked `domain_tot_pages(d)` read on pCPU B (reader side):**
   - Path B1 (guest or stubdom): `HYPERVISOR_memory_op(XENMEM_current_reservation, ...)` -> `xen/common/memory.c:1664` `xsm_memory_stat_reservation(XSM_TARGET, curr_d, d)` (permitted by `xen/include/xsm/dummy.h:250-255`) -> `xen/common/memory.c:1674` `rc = domain_tot_pages(d)` (no `d->page_alloc_lock`).
   - Path B2 (dom0 polling, e.g., `qmemman` `refresh_mem_actual` / `xc.domain_getinfo`): `HYPERVISOR_domctl(XEN_DOMCTL_getdomaininfo)` -> `xen/common/domctl.c:96` `info->tot_pages = domain_tot_pages(d)` (no `d->page_alloc_lock`, and no domctl lock since XSA-492).
   - Path B3 (dom0 PoD update): `HYPERVISOR_memory_op(XENMEM_set_pod_target)` -> `xen/arch/x86/mm.c:4944` -> `xen/arch/x86/mm/p2m-pod.c:315,327` `domain_tot_pages(d)` (holds `pod_lock`, no `d->page_alloc_lock`, unlike `p2m_pod_get_mem_target` at line 359 which takes `lock_page_alloc`).
   - Other unlocked call sites: `xen/common/grant_table.c:2424` (after `nrspin_unlock(&e->page_alloc_lock)` in `gdprintk`), `xen/arch/x86/domain.c:212` (`dump_pageframe_info`), `xen/common/numa.c:755`, `xen/common/keyhandler.c:289`.

### What the attacker controls and what goes wrong

`struct domain` documents `d->page_alloc_lock` as protecting `d->tot_pages` and `d->extra_pages` (`xen/include/xen/sched.h:407-425`), and `domain_tot_pages()` subtracts the two 32-bit unsigned fields with only a debug `ASSERT` (`xen/include/xen/sched.h:693-698`):

```c
/* Return number of pages currently posessed by the domain */
static inline unsigned int domain_tot_pages(const struct domain *d)
{
    ASSERT(d->extra_pages <= d->tot_pages);

    return d->tot_pages - d->extra_pages;
}
```

In `assign_pages()` (`xen/common/page_alloc.c:2609-2650`), when assigning a `PGC_extra` page (`nr >= 1`), `d->extra_pages` is incremented at line 2611 **before** `d->tot_pages` is incremented via `domain_adjust_tot_pages(d, nr)` at line 2648:

```c
    if ( pg[0].count_info & PGC_extra )
    {
        d->extra_pages += nr;
        memflags &= ~MEMF_no_refcount;
    }
    ...
    if ( !(memflags & MEMF_no_refcount) )
    {
        if ( unlikely(d->tot_pages + nr < nr) )
        {
            ...
            if ( pg[0].count_info & PGC_extra )
                d->extra_pages -= nr;
            rc = -E2BIG;
            goto out;
        }

        if ( unlikely(domain_adjust_tot_pages(d, nr) == nr) )
            get_knownalive_domain(d);
    }
```

Between lines 2611 and 2648 on pCPU A (and even regardless of store order if a lockless reader loads `d->tot_pages` before `d->extra_pages`), `d->extra_pages` exceeds `d->tot_pages` by `nr` whenever `d` had `d->tot_pages == d->extra_pages` (`domain_tot_pages(d) == 0`).

Consequences:
- `shown` (debug builds, `CONFIG_DEBUG=y`): `ASSERT(d->extra_pages <= d->tot_pages)` at `xen/include/xen/sched.h:695` fails on pCPU B, triggering a host-wide hypervisor crash (BUG/assertion failure).
- `shown` (release builds, Qubes default `# CONFIG_DEBUG is not set`): `ASSERT` is compiled out, and `d->tot_pages - d->extra_pages` underflows 32-bit `unsigned int` to `0xffffffff` (`4,294,967,295` pages, ~16 TiB).
  - `XENMEM_current_reservation` (`xen/common/memory.c:1674`) zero-extends `0xffffffffU` to `long rc = 4294967295` and returns it to the caller.
  - `XEN_DOMCTL_getdomaininfo` (`xen/common/domctl.c:96`) writes `info->tot_pages = 0xffffffff` to dom0 callers.
  - `p2m_pod_set_mem_target()` (`xen/arch/x86/mm/p2m-pod.c:315,327`) observes `domain_tot_pages(d) == 0xffffffff`, corrupting `populated = domain_tot_pages(d) - p2m->pod.count` and making `target < domain_tot_pages(d)` spuriously true.
- `inferred` (dom0 `qmemman` impact in Qubes OS): `qubes/qmemman/systemstate.py:180,194-199` populates `dom.mem_current = domain["mem_kb"] * 1024` and `dom.mem_actual = max(dom.mem_current, dom.last_target)` directly from `xc.domain_getinfo()`, so observing `info->tot_pages == 0xffffffff` injects a ~16 TiB `mem_current`/`mem_actual` value into that balancing cycle's accounting. Full downstream behavior of `qmemman` (`algo.py`) on a transient ~16 TiB `mem_actual` was not traced end to end.

### Preconditions under Qubes defaults

- Target domain `d` is an HVM qube (which runs with a PV64 Linux stub domain under Qubes defaults, `qubes-core-admin/templates/libvirt/xen.xml:187-200`, `linux-stubdom` defaults `True`).
- Attacker controls the PV64 stub domain (in threat model); no cooperation from the HVM guest is required because `XSM_TARGET` allows the stubdom to call `XENMEM_decrease_reservation` and `XENMEM_current_reservation` on `d`, and `XSM_DM_PRIV` allows `XEN_DMOP_create_ioreq_server` / `XENMEM_acquire_resource(XENMEM_resource_ioreq_server)` / `XEN_DMOP_destroy_ioreq_server`.
- Two physical CPUs executing concurrently (stubdom with >=2 vCPUs racing itself, or 1-vCPU stubdom racing either the HVM guest's `XENMEM_current_reservation` or dom0's `XEN_DOMCTL_getdomaininfo`).
- XSM is disabled (`# CONFIG_XSM is not set` in Qubes `xen/.config`), so `xen/include/xsm/dummy.h` applies.
- `CONFIG_DEBUG` is **not** set in Qubes release Xen (`# CONFIG_DEBUG is not set` in `xen/.config`), so the `ASSERT` crash does **not** occur on stock Qubes release builds; only the `0xffffffff` unsigned underflow occurs on release builds.
- What could not be established from source alone: whether a default Qubes Linux stubdom is configured with 1 vCPU or >1 vCPU (1 vCPU still allows racing dom0 `getdomaininfo` or the HVM guest), and whether `qmemman` suffers a persistent error or crash vs a one-cycle accounting glitch if it catches `info->tot_pages == 0xffffffff`.

### Decisive observation for a lab test

- On a debug Xen build (`CONFIG_DEBUG=y`), with an HVM target domain `d` whose regular pages have been decreased to 0 (`d->tot_pages == d->extra_pages`), running concurrent loops of ioreq-server create + `XENMEM_acquire_resource(XENMEM_resource_ioreq_server)` + destroy against `XENMEM_current_reservation(d)` (or `XEN_DOMCTL_getdomaininfo(d)`) triggers `Assertion 'd->extra_pages <= d->tot_pages' failed at include/xen/sched.h:695`.
- On a release Qubes Xen build (`# CONFIG_DEBUG is not set`), the same concurrent loop produces at least one return value of `0xffffffff` (`4294967295`) from `XENMEM_current_reservation(d)` or `info->tot_pages == 0xffffffff` (`mem_kb == 17179869180`) from `XEN_DOMCTL_getdomaininfo(d)` even though `d->max_pages` is orders of magnitude smaller.

### Duplicate search

- **Upstream `git log -L 710,715:xen/include/xen/sched.h` in `/srv/qubes-lab/repos/xen` (QubesOS/xen dev-qubes, 4.23-unstable):** Introduced by commit `c793d13944b4` (2020-01-30, *"mm: make pages allocated with MEMF_no_refcount safe to assign"*), which changed `domain_tot_pages()` from `return d->tot_pages;` to `ASSERT(d->extra_pages <= d->tot_pages); return d->tot_pages - d->extra_pages;` and added `d->extra_pages += nr` before `domain_adjust_tot_pages(d, nr)` in `assign_pages()`. Still identical and unfixed in newest upstream (`xen/include/xen/sched.h:710-715`, `xen/common/page_alloc.c:2631-2670`).
- **`xsa-history.tsv`:** No XSA covers `domain_tot_pages()` or `d->extra_pages` racing unlocked readers. (XSA-492 touched `sched.h` and `seqcount.h` to make `getdomaininfo()` run without the domctl lock, which widens concurrent access to unlocked `domain_tot_pages(d)` at `xen/common/domctl.c:96`.)
- **Tracker grep (`/srv/qubes-lab/tracker`):** No finding covers the intra-`domain_tot_pages()` `d->extra_pages > d->tot_pages` race and `unsigned int` underflow/`ASSERT` failure. Related but distinct: `work/XF44-0122/FINDINGS.md` (`LEAD X44-0122-03`) reported an unlocked *double read* TOCTOU of `domain_tot_pages(d)` between lines 315 and 327 of `p2m_pod_set_mem_target()` (`xen/arch/x86/mm/p2m-pod.c`).

### Comparison with r43

- `r43` (Xen 4.19.6-9) has the **exact same code** in `xen/include/xen/sched.h:659-664` (`domain_tot_pages`) and `xen/common/page_alloc.c:2378-2417` (`assign_pages`), and identical unlocked callers in `memory.c`, `domctl.c`, and `p2m-pod.c`.

### Variants

- Ran `xenidx.py similar r44:xen/include/xen/sched.h:domain_tot_pages -k 15` and `xenidx.py query --tree r44 "reading two page counters without lock causing unsigned subtraction underflow or ASSERT failure" -k 15`:
  - `xen/common/page_alloc.c:514` `domain_adjust_tot_pages`: explicitly asserts `rspin_is_locked(&d->page_alloc_lock)`.
  - `xen/common/page_alloc.c:522` `domain_set_outstanding_pages`: acquires `d->page_alloc_lock` and `heap_lock` before calling `domain_tot_pages(d)` (safe).
  - `xen/arch/x86/mm/paging.c:962` `arch_get_paging_mempool_size` and `xen/arch/x86/mm/hap/hap.c:330` `hap_get_allocation`: read `d->arch.paging.total_pages + d->arch.paging.p2m_pages` (addition, not subtraction, so no underflow; called under paging lock or domctl).
  - `xen/arch/x86/domain.c:206` `dump_pageframe_info`: calls `domain_tot_pages(d)` at line 212 *before* taking `d->page_alloc_lock` at line 220 (another unlocked caller of the same defect, dom0 debug key only).
  - `xen/arch/x86/mm/p2m-pod.c:352` `p2m_pod_get_mem_target`: properly takes `lock_page_alloc(p2m)` around `domain_tot_pages(d)`, unlike `p2m_pod_set_mem_target()` at lines 315 and 327.

### Optional features, modes, and parameters

- **HVM mode with PV64 Linux stub domain (`virt_mode=hvm`, `linux-stubdom=True`):** Qubes default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:187-200`; AppVMs default to PVH without stubdom, while HVM qubes such as `sys-net`/Windows/HVM templates use `stubdom-linux`). Guest cannot change its own `virt_mode` or attach a stubdom.
- **`CONFIG_IOREQ_SERVER=y`:** Enabled in Qubes `xen/.config`. Not guest-changeable.
- **`CONFIG_XSM` (unset):** Disabled in Qubes `xen/.config` (`# CONFIG_XSM is not set`), using `xen/include/xsm/dummy.h`. Not guest-changeable.
- **`CONFIG_DEBUG` (unset):** Disabled in Qubes `xen/.config` (`# CONFIG_DEBUG is not set`), compiling out `ASSERT()` at `sched.h:695`. Not guest-changeable.
- **Stubdom vCPU count:** `unknown` (not verified in libxl/libvirt XML; 1 vCPU is still sufficient when racing dom0 `getdomaininfo` or HVM guest `XENMEM_current_reservation`).

### Ratings

- `defect: medium` — `domain_tot_pages()` reads two correlated fields protected by `d->page_alloc_lock` without synchronization while `assign_pages()` updates `d->extra_pages` before `d->tot_pages`, creating a real race window that triggers a debug `ASSERT` host crash and a release-build `unsigned int` underflow (`0xffffffff`) across multiple unlocked callers (`memory.c:1674`, `domctl.c:96`, `p2m-pod.c:315,327`).
- `trigger under Qubes defaults: low` — Under Qubes release defaults (`# CONFIG_DEBUG is not set`), the `ASSERT` is compiled out so no hypervisor crash occurs; triggering the `0xffffffff` underflow requires an HVM+stubdom configuration where the target domain's normal pages are reduced to 0 simultaneously with an `ioreq_server` `PGC_extra` allocation inside a narrow race window (~dozens of instructions between `page_alloc.c:2611` and `2648`), and the direct effect in Xen is a transient bogus page count (`0xffffffff`) returned by `XENMEM_current_reservation` or `XEN_DOMCTL_getdomaininfo` rather than memory corruption or isolation break.
