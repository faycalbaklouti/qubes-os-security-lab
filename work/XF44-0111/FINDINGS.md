# Findings — X44-0111 (`xen/arch/x86/mm.c:1-1404`, tree `r44`)

## LEAD X44-0111-01 | xen/arch/x86/mm.c:1027 | Foreign WC mapping of HVM page races `_PGT_non_coherent` against non-atomic `PGT_validated` write

### Path from attacker to the line
- Entry path A (PV64 stub domain mapping a page of its HVM target):
  - `HYPERVISOR_mmu_update` -> `do_mmu_update()` (`xen/arch/x86/mm.c:3986`) -> `mod_l1_entry()` (`xen/arch/x86/mm.c:4142`, definition `:2152`) -> `get_page_from_l1e(nl1e, pt_dom, pg_dom)` (`xen/arch/x86/mm.c:2223`, definition `:847`) -> `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` (`xen/arch/x86/mm.c:1027`).
  - Alternative entry: `HYPERVISOR_update_va_mapping_otherdomain` -> `do_update_va_mapping_otherdomain()` -> `mod_l1_entry()` (`xen/arch/x86/mm.c:4508`) -> `get_page_from_l1e()` (`xen/arch/x86/mm.c:2223` -> `:1027`).
- Concurrent path B (first `PGT_writable_page` type validation on the same HVM page on another pCPU):
  - Any hypercall that acquires `PGT_writable_page` on an HVM page with initial `type_info == 0` — e.g., `do_grant_table_op` -> `map_grant_ref()` (`xen/common/grant_table.c:1197,1219`) or `acquire_grant_for_copy()` (`xen/common/grant_table.c:3046`), `EVTCHNOP_init_control` -> `evtchn_fifo_init_control()` (`xen/common/event_fifo.c:431`), `VCPUOP_register_vcpu_info` -> `map_guest_area()` (`xen/common/domain.c:1879`), or `XENMEM_acquire_resource` (`xen/common/memory.c:2137`) -> `get_page_type(page, PGT_writable_page)` (`xen/arch/x86/mm.c:3156`) -> `_get_page_type()` (`xen/arch/x86/mm.c:2895`) -> non-atomic `page->u.inuse.type_info |= PGT_validated;` (`xen/arch/x86/mm.c:3122`).

### What the attacker controls and what goes wrong
A PV64 stub domain (`l1e_owner`) whose `cache_flush_permitted(l1e_owner)` is true can choose `foreigndom = target_hvm` (`pg_owner`, where `paging_mode_external(pg_owner)` is true) and supply an L1 PTE `nl1e` with `_PAGE_PRESENT | _PAGE_RW | _PAGE_WC` pointing to a RAM page of `target_hvm`.

In `xen/arch/x86/mm.c:1002-1028`:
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

Because `l1e_owner != pg_owner` and `paging_mode_external(pg_owner)` is true, `write` is `false` and `get_page_from_l1e()` skips `get_page_type(page, PGT_writable_page)`. On CPUs without `X86_FEATURE_XEN_SELFSNOOP`, line 1027 still sets `_PGT_non_coherent` in `page->u.inuse.type_info` without holding a type reference.

Concurrently, `_get_page_type()` (`xen/arch/x86/mm.c:3023-3028`, `:3115-3122`) assumes exclusive write access to `page->u.inuse.type_info` while the page is validate-locked (`type_count == 1`, `!PGT_validated`):
```c
    /*
     * The page is in the "validate locked" state.  We have exclusive access,
     * and any concurrent callers are waiting in the cmpxchg() loop above.
     */
    ...
    /*
     * per validate_page(), non-atomic updates are fine here.
     */
    if ( type == PGT_writable_page || type == PGT_shared_page )
        page->u.inuse.type_info |= PGT_validated;
```

Consequences:
- (`shown`) Data race / lost update on `page->u.inuse.type_info`: if `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` (`mm.c:1027`) executes between the load and store of the non-atomic read-modify-write `page->u.inuse.type_info |= PGT_validated;` (`mm.c:3122`), the store overwrites `type_info` with `_PGT_non_coherent` cleared.
- (`shown`) When the page is later freed (`cleanup_page_mappings()` at `xen/arch/x86/mm.c:2506`), `__test_and_clear_bit(_PGT_non_coherent, &page->u.inuse.type_info)` observes `0` and skips `cache_flush(addr, PAGE_SIZE)`.
- (`inferred`) Bypass of the XSA-402 (CVE-2022-26364) cache-coherency flush on non-Self-Snoop CPUs before the page is returned to the heap, where `alloc_xenheap_pages()` uses `MEMF_no_scrub` (`xen/common/page_alloc.c:2475,2521`) and `scrub_page_cold()` uses non-temporal `movnti` (`xen/arch/x86/lib/scrub-page.S:10-13`); whether stale cache lines survive into a subsequent PV/Xen allocation with security impact depends on CPU microarchitecture and reallocation path (not established by source review alone).

### Preconditions under Qubes defaults and unknowns
- Host CPU lacks `X86_FEATURE_XEN_SELFSNOOP` (`xen/arch/x86/cpu/intel.c:104` sets it only on Intel IvyBridge and newer; all AMD CPUs lack it).
- Attacker controls a PV64 stub domain (`sys-net-dm` or `sys-usb-dm`) with `cache_flush_permitted(d)` true (granted via PCI BAR iomem/ioport permissions) and `XSM_TARGET` over its HVM target (`sys-net` or `sys-usb`). XSM is off (dummy policy allows `XSM_TARGET` for a stubdom targeting its HVM domain).
- Concurrent first `PGT_writable_page` transition on the target HVM page from another pCPU (e.g., HVM guest or peer grant map/copy).
- Unknown from source review alone: practical race hit rate and whether stale WC/WB cache lines persist past heap reallocation on a specific AMD microarchitecture (e.g., Zen 5) into an exploitable state.

### Decisive observation for a lab test
On an AMD host (`!X86_FEATURE_XEN_SELFSNOOP`), instrument or inspect `page->u.inuse.type_info` when one CPU runs `get_page_from_l1e()` (`mm.c:1027`) for a foreign `_PAGE_WC | _PAGE_RW` mapping of an HVM page while another CPU executes `_get_page_type(page, PGT_writable_page)` (`mm.c:3122`) on the same page with initial `type_info == 0`. Observe `page->u.inuse.type_info` after both calls complete: a lost update is confirmed if `get_page_from_l1e()` returned `0` with the `_PAGE_WC | _PAGE_RW` branch taken yet `PGT_non_coherent` is `0` on `page->u.inuse.type_info` (and `cleanup_page_mappings()` at `mm.c:2506` does not run `cache_flush()` when the page is freed). Making `mm.c:3122` atomic (`set_bit(_PGT_validated, &page->u.inuse.type_info)`) or using `cmpxchg` eliminates the lost bit.

### Duplicate search
- Newest upstream `QubesOS/xen` (`dev-qubes` in `/srv/qubes-lab/repos/xen` on `aws`): `git log -L` on `set_bit(_PGT_non_coherent, ...)` (line 1070 upstream, introduced by `c1c9cae3a9` XSA-402) and `page->u.inuse.type_info |= PGT_validated;` (line 3136 upstream, last moved by `15d93068e3`) confirms neither site has been fixed upstream.
- `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c` (`xen/arch/x86/include/asm/mm.h` lists XSA-402 `c1c9cae3a9` which introduced `_PGT_non_coherent`).
- Tracker grep (`/srv/qubes-lab/tracker/`): `work/EXP-U26/notes/02-pv-mmu-physdev.md` summarizes `get_page_from_l1e` generally but does not identify this race; no advisory, issue, or PR covers it.

### Comparison with `r43`
Present identically in `r43`: `xen/arch/x86/mm.c:1029-1031` (`set_bit(_PGT_non_coherent, &page->u.inuse.type_info)`) and `xen/arch/x86/mm.c:3122-3123` (`page->u.inuse.type_info |= PGT_validated;`).

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/mm.c:get_page_from_l1e -k 15`: checked `put_page_from_l1e`, `get_page_from_l{2,3,4}e`, `mod_l1_entry`, `promote_l1_table`, `map_guest_l1e`; none write `type_info` without holding a type reference.
- `xenidx.py query --tree r44 "non-atomic update to page type_info racing with set_bit PGT_non_coherent or foreign mapping without type ref" -k 15` plus full tree grep of `type_info.*=` across `xen/arch/x86/`:
  - `mm.c:3112` (`page->u.inuse.type_info &= ~PGT_non_coherent;` in `_get_page_type`): same non-atomic pattern if `type == PGT_shared_page` on an HVM page, but `CONFIG_MEM_SHARING` is disabled in Qubes `r44`.
  - `mm.c:2650,2655,2667,2676` (`validate_page`), `mm.c:2772,2779` (`_put_final_page_type`), `domain.c:2380,2407` (`relinquish_memory`): only operate on PV page-table/segdesc pages (`!paging_mode_external`), where `get_page_from_l1e` acquires `PGT_writable_page` before `:1027` and cannot race.
  - `mm.c:2497` (`cleanup_page_mappings`), `mm.c:4443`, `mm.c:494-496` (`share_xen_page_with_guest`): run with `count_info` refcount 0, so no `get_page_from_l1e` general reference can exist concurrently.

### Optional features / Qubes defaults
- **HVM mode for PCI driver domains (`sys-net`, `sys-usb`)**: default `"hvm"` when PCI devices are assigned (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`); guest cannot change it.
- **PV64 Linux stub domain for HVM qubes**: default `stubdom-linux` (`qubes-core-admin/templates/libvirt/xen.xml:187-200`), created as `LIBXL_DOMAIN_TYPE_PV` (`tools/libs/light/libxl_dm.c:2070`); guest cannot change it.
- **Stubdom `cache_flush_permitted(d)` via PCI iomem/ioport caps**: enabled by default for PCI-passthrough stubdoms because `libxl__add_pcis(egc, ao, dm_domid, ...)` (`tools/libs/light/libxl_dm.c:2251`) invokes `pci_add_dm_done()` -> `xc_domain_ioport_permission` / `xc_domain_iomem_permission` on `dm_domid` (`tools/libs/light/libxl_pci.c:1352,1362`); guest cannot change it.
- **`X86_FEATURE_XEN_SELFSNOOP`**: hardware-dependent; off on all AMD CPUs and pre-IvyBridge Intel CPUs (`xen/arch/x86/cpu/intel.c:90-105`); guest cannot change it.
- **XSM**: disabled in Qubes (`# CONFIG_XSM is not set` in `xen/.config`); dummy policy grants `XSM_TARGET` from stubdom to its target HVM; guest cannot change it.

### Ratings
- `defect: high` — Clear concurrency bug where `get_page_from_l1e:1027` violates `_get_page_type`'s exclusive-writer invariant for `page->u.inuse.type_info`, allowing a non-atomic `|=` at `mm.c:3122` to silently drop `_PGT_non_coherent` and skip the XSA-402 `cache_flush()` at `mm.c:2506`.
- `trigger under Qubes defaults: medium` — All software preconditions hold by default for `sys-net-dm` / `sys-usb-dm` in Qubes OS, but reaching line 1027 requires a non-Self-Snoop host CPU (AMD or pre-IvyBridge Intel) and winning a narrow race against a concurrent first `get_page_type(page, PGT_writable_page)` validation on a target HVM page.
