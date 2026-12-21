# Findings: X44-0098 (`xen/common/grant_table.c:2591-4073`)

## LEAD X44-0098-01 | xen/common/grant_table.c:3887 | `gnttab_release_mappings()` drops foreign grant page references before `pci_release_devices()` and `iommu_free_pgtables()`

### Path from the attacker to the line
1. **Mapping setup (attacker = driver domain `d`, e.g., `sys-net` or `sys-usb` with a passthrough PCI device):**
   - `d` invokes `__HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref)` -> `do_grant_table_op()` (`xen/common/grant_table.c:3723-3736`) -> `gnttab_map_grant_ref()` (`1386`) -> `map_grant_ref()` (`1004`).
   - For an HVM/PVH driver domain (`paging_mode_external(d)` true), `GNTMAP_host_map` acquires a page reference (and writable type reference if `!paging_mode_external(rd)`) on the granting domain `rd`'s page `pg` (`grant_table.c:1192-1228`), records `map->flags` in `d->grant_table->maptrack`, and calls `create_grant_host_mapping()` -> `create_grant_p2m_mapping()` (`xen/arch/x86/hvm/grant_table.c:15-35`) -> `p2m_add_page(d, gfn, frame, PAGE_ORDER_4K, p2m_grant_map_rw/ro)` (`xen/arch/x86/mm/p2m.c:623`).
   - `p2m_set_entry()` installs the foreign MFN into `d`'s EPT (`xen/arch/x86/mm/p2m-ept.c:137-148`, `entry->r = entry->w = 1`) and IOMMU page tables (`xen/arch/x86/include/asm/p2m.h:1014-1023`, `IOMMUF_readable | IOMMUF_writable` for `p2m_grant_map_rw`, either via shared EPT `iommu_use_hap_pt(d)` or via `iommu_legacy_map`). No additional page reference is taken by the P2M/IOMMU for `p2m_grant_map_*`.
   - For a PV domain with IOMMU (`gnttab_need_iommu_mapping(d)` true), `GNTMAP_device_map` installs a 1:1 IOMMU mapping via `iommu_legacy_map()` (`grant_table.c:1248-1295`).
2. **Teardown (`domain_kill()` triggered on `d` while a PCI device is still assigned to `d`):**
   - Dom0 calls `XEN_DOMCTL_destroydomain` -> `domain_kill(d)` (`xen/common/domain.c:1318-1335`):
     - `domain_pause(d)` (`1319`) stops vCPUs only (does not stop PCI device DMA).
     - `domain_teardown(d)` (`1327`) -> `PROGRESS(gnttab_mappings)` -> `gnttab_release_mappings(d)` (`xen/common/domain.c:712`, `xen/common/grant_table.c:3887`).
     - `evtchn_destroy(d)` (`xen/common/domain.c:1330`).
     - `domain_relinquish_resources(d)` (`xen/common/domain.c:1333`) -> `pci_release_devices(d)` (`xen/arch/x86/domain.c:2483`) -> `iommu_free_pgtables(d)` (`2489`) -> `relinquish_p2m_mapping(d)` (`2522`) -> `paging_teardown(d)` (`2529`).

### What the attacker controls and what goes wrong
The driver domain `d` controls which foreign grant references it leaves mapped in `d->grant_table->maptrack`, how many maptrack entries exist (up to `gnttab_max_maptrack_frames=4096`, i.e., `1,048,576` entries at `256` entries/page under Qubes defaults), and the placement of target grant handles near the top of `maptrack_limit` (which `gnttab_release_mappings()` processes first because it iterates backwards from `gt->maptrack_limit` down to `0`). `d` also controls its assigned PCI device's DMA ring/descriptors targeting the grant-mapped GFN.

In `xen/common/domain.c:1326-1335`:
```c
    case DOMDYING_dying:
        rc = domain_teardown(d);
        if ( rc )
            break;
        rc = evtchn_destroy(d);
        if ( rc )
            break;
        rc = domain_relinquish_resources(d);
        if ( rc != 0 )
            break;
```

In `xen/common/domain.c:711-715` (`domain_teardown()`):
```c
    PROGRESS(gnttab_mappings):
        rc = gnttab_release_mappings(d);
        if ( rc )
            return rc;
```

In `xen/common/grant_table.c:3912-3925, 3958-4019` (`gnttab_release_mappings()`):
```c
        if ( handle < gt->maptrack_limit && !(handle % MAPTRACK_PER_PAGE) )
        {
            gt->maptrack_limit = handle;
            FREE_XENHEAP_PAGE(gt->maptrack[nr_maptrack_frames(gt)]);

            if ( hypercall_preempt_check() )
                return -ERESTART;
        }
        ...
            if ( map->flags & GNTMAP_host_map )
            {
                BUG_ON(!(act->pin & GNTPIN_hstw_mask));
                act->pin -= GNTPIN_hstw_inc;
                if ( pg && gnttab_release_host_mappings(d) )
                {
                    if ( gnttab_host_mapping_get_page_type(false, d, rd) )
                        put_page_type(pg);
                    put_page(pg);
                }
            }
        }

        reduce_status_for_pin(rd, act, status, map->flags & GNTMAP_readonly);
        ...
        radix_tree_delete(&gt->maptrack_tree, mfn_x(mfn));
```

With `xen/arch/x86/include/asm/grant_table.h:64`:
```c
#define gnttab_release_host_mappings(domain) ( paging_mode_external(domain) )
```

Consequences:
- **Premature release of foreign page/type references and grant status flags while P2M/IOMMU grant mappings remain active (`shown`):** For HVM/PVH domains (`paging_mode_external(d)` true), `gnttab_release_mappings()` immediately executes `put_page_type(pg)` / `put_page(pg)` (`3972-3973, 3990-3995`) and clears `GTF_reading | GTF_writing` in `rd` (`3999`) without removing `p2m_grant_map_rw`/`p2m_grant_map_ro` from `d`'s P2M or IOMMU page tables, and before `pci_release_devices(d)` (`arch/x86/domain.c:2483`) or `iommu_free_pgtables(d)` (`2489`) runs. For PV domains with `GNTMAP_device_map`, it similarly drops `put_page(pg)` / `put_page_and_type(pg)` (`3964-3965, 3982-3983`) and removes the `maptrack_tree` node (`4018`) without calling `iommu_legacy_unmap()`.
- **Preemptible teardown window (`shown`):** `gnttab_release_mappings()` checks `hypercall_preempt_check()` every `MAPTRACK_PER_PAGE` (`256`) entries (`3923`), returning `-ERESTART` to dom0, followed by `vcpu_teardown`, `arch_domain_teardown`, and `evtchn_destroy` before `pci_release_devices(d)` begins.
- **DMA use-after-free of granting domain memory or reallocated host/dom0/other-qube pages (`inferred`):** Once `gnttab_release_mappings()` clears `GTF_reading | GTF_writing` and drops `d`'s reference on `pg`, `rd` observes the grant as inactive and may reuse `pg` for sensitive data or return `pg` to Xen (e.g., via `XENMEM_decrease_reservation` or `rd` teardown), allowing Xen to reallocate that MFN to another domain, dom0, or Xen while `d`'s still-assigned PCI device retains active DMA translation to that MFN through `d`'s IOMMU/EPT until `pci_release_devices(d)` and `iommu_free_pgtables(d)` complete.

### Preconditions under Qubes defaults (and what could not be established)
- **Domain type & hardware:** `d` is a driver domain (`sys-net`, `sys-usb`) with an assigned PCI device (`virt_mode='hvm'`, `paging_mode_external(d)` true, IOMMU enabled) that holds an active grant mapping from another domain `rd` (such as an AppVM or `sys-firewall` sharing buffers with `sys-net`).
- **XSM:** Dummy XSM policy (`CONFIG_XSM` unset). `GNTTABOP_map_grant_ref` uses `XSM_HOOK` (allowed). `domain_kill()` is dom0-only (`XEN_DOMCTL_destroydomain`).
- **Critical toolstack precondition under Qubes defaults:** In normal `libxl` domain destruction (`tools/libs/light/libxl_domain.c:1247`), `libxl__destroy_domid()` calls `libxl__device_pci_destroy_all()` -> `libxl_pci.c:2172` `xc_deassign_device(CTX->xch, domid, bdf)` **before** calling `xc_domain_destroy()` (`libxl_domain.c:1639`). When `xc_deassign_device()` succeeds, the PCI device is detached/quarantined out of `d`'s IOMMU context before `domain_kill()` enters `gnttab_release_mappings()`. Reaching `gnttab_release_mappings()` with a live assigned PCI device therefore requires either:
  1. `xc_deassign_device()` failing during `libxl__device_pci_destroy_all()` — notably `tools/libs/light/libxl_pci.c:2172-2175, 2195` logs the `xc_deassign_device()` error and unconditionally resets `rc = 0`, allowing `libxl__destroy_domid()` to proceed to `xc_domain_destroy()` with the device still assigned; or
  2. `XEN_DOMCTL_destroydomain` / `xc_domain_destroy()` being invoked directly without prior PCI deassignment (or via a non-libxl toolstack / error path).
- **Not established by source review alone:** Whether an untrusted driver domain or its stubdom can reliably induce `xc_deassign_device()` to fail under Qubes's libvirt/libxl teardown path was not traced end to end in this chunk-scoped review.

### Decisive observation for a lab test
Attach a PCI device (or emulated PCI DMA device in a nested IOMMU-enabled lab) to an HVM domain `d` holding an active RW grant mapping of a page `P` from domain `rd` (alongside a large maptrack table so `gnttab_release_mappings()` preempts). Trigger `domain_kill(d)` while the PCI device remains assigned to `d` (bypassing `xc_deassign_device()` or forcing it to fail). Observe in Xen instrumentation / logs that:
1. `gnttab_release_mappings(d)` executes `put_page(P)` and clears `GTF_reading | GTF_writing` in `rd`'s grant entry while `d->pdev_list` is still non-empty and `P`'s `p2m_grant_map_rw` / IOMMU PTE is still present and writable; and
2. `pci_release_devices(d)` and `iommu_free_pgtables(d)` execute strictly afterwards (across one or more `-ERESTART` continuations), during which `rd` can already drop `P`'s refcount to zero via `XENMEM_decrease_reservation` while `d`'s IOMMU entry for `P` remains valid.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`):** Unfixed. `xen/common/domain.c:712, 1327` still calls `domain_teardown(d)` -> `gnttab_release_mappings(d)` before `domain_relinquish_resources(d)`, and `xen/arch/x86/domain.c:2487` still runs `pci_release_devices(d)` inside `domain_relinquish_resources(d)`.
- **`git log` / history:** Commit `db74dfce16` (2005) originally placed `gnttab_release_mappings()` after `domain_relinquish_resources()`; commit `b1ee10be56` (2021, XSA-380 / CVE-2021-28698) moved `gnttab_release_mappings()` into `domain_teardown()` (`PROG_gnttab_mappings`) ahead of `domain_relinquish_resources()` to add preemption.
- **`xsa-history.tsv`:** XSA-380 (`b1ee10be56`) introduced this ordering; no later XSA in `xsa-history.tsv` moved `pci_release_devices()`/`iommu_free_pgtables()` ahead of `gnttab_release_mappings()`.
- **Tracker (`/srv/qubes-lab/tracker`) and `JUDGE-QUEUE`:** **Already tracked as `EXP-U67-02`** in `/srv/qubes-lab/tracker/work/EXP-U67/finding-02/report.md` (and `findings.json`, `SUMMARY.md`, `PATCH-SPEC.md`, `PROSE-SPEC.md`). Not found in `/srv/qubes-lab/tracker/docs/submissions.md` or `JUDGE-QUEUE/` (only `EXP-U67`'s separate `gnttab_cache_flush` finding was sent via `EXP-U67-gnttab-cache-flush-mail`).

### Comparison with `r43`
Identical defect in `r43` (Xen 4.19.6 + `release4.3` rel 9):
- `xen/common/grant_table.c:3880-4020`: `gnttab_release_mappings()` body is byte-identical to `r44:3887-4027`.
- `xen/common/domain.c:460, 1027, 1033`: `domain_kill()` calls `domain_teardown(d)` (`gnttab_release_mappings(d)`) before `domain_relinquish_resources(d)`.
- `xen/arch/x86/domain.c:2417, 2423`: `pci_release_devices(d)` and `iommu_free_pgtables(d)` run inside `domain_relinquish_resources(d)` after `gnttab_release_mappings(d)`.

### Variants checked (`xenidx.py`)
Ran:
- `xenidx.py similar r44:xen/common/grant_table.c:gnttab_release_mappings -k 15`
- `xenidx.py query --tree r44 "release foreign page references or mappings during domain teardown before PCI devices or IOMMU page tables are torn down" -k 15`

Hits inspected:
1. `xen/common/grant_table.c:unmap_common` (`1410-1604`) + `unmap_common_complete` (`1607-1677`): **Clean.** Normal runtime `GNTTABOP_unmap_grant_ref` removes the P2M mapping (`replace_grant_host_mapping`, `1526`) and IOMMU mapping (`iommu_legacy_unmap`, `1579`) in `unmap_common()` before `unmap_common_complete()` drops `put_page()`/`put_page_type()` (`1639-1662`).
2. `xen/arch/x86/mm/p2m.c:relinquish_p2m_mapping` (`2132-2190`): **Clean.** Runs at `arch/x86/domain.c:2522` strictly after `pci_release_devices()` (`2483`) and `iommu_free_pgtables()` (`2489`).
3. `xen/arch/x86/mm/p2m-basic.c:p2m_teardown` (`148-194`): **Clean.** Runs inside `paging_teardown()` (`arch/x86/domain.c:2529`) strictly after `pci_release_devices()` and `iommu_free_pgtables()`.
4. `xen/drivers/passthrough/x86/iommu.c:iommu_free_pgtables` (`592-619`) and `xen/drivers/passthrough/pci.c:pci_release_devices` (`961-1018`): **Clean order between themselves** (`pci_release_devices` at `2483` precedes `iommu_free_pgtables` at `2489`), confirming the inversion is specifically `gnttab_release_mappings()` running ahead of both in `domain_teardown()`.
5. `xen/common/grant_table.c:grant_table_destroy` (`4077-4104`): **Clean.** Runs in `complete_domain_destroy()` after RCU grace period when all mappings and devices are gone.
6. `xen/common/grant_table.c:release_grant_for_copy` (`2531-2590`) / `gnttab_copy_release_buf` (`2979-3001`): **Clean.** Short-lived host `map_domain_page` copies do not create P2M or IOMMU mappings.

### Optional features, modes, and parameters
- **PCI passthrough (`sys-net`, `sys-usb`) & `virt_mode='hvm'`:** Enabled by default on Qubes OS for driver domains with assigned PCI devices (`qubes-core-admin/qubes/vm/qubesvm.py:261-263` `_default_virt_mode()` returns `"hvm"` when PCI devices are assigned; `templates/libvirt/xen.xml:10, 178`). Guest cannot change this.
- **IOMMU (`iommu=on`, VT-d / AMD-Vi, shared EPT `iommu_use_hap_pt`):** Required and enabled by default in Qubes OS for PCI passthrough (`qubes-core-admin/qubes/app.py:376`, `qubes-vmm-xen/1014-libxl-conditionally-allow-PCI-passthrough-on-PV-with.patch`). Guest cannot change this.
- **`gnttab_max_maptrack_frames`:** Set to `4096` (`1,048,576` maptrack entries) by Qubes OS (`qubes-vmm-xen/xen.spec.in:773, 783`), widening the preemptible teardown window. Guest cannot change the cap, but controls how many entries up to the cap it populates.
- **Toolstack pre-deassignment (`libxl__device_pci_destroy_all` -> `xc_deassign_device`):** Runs before `xc_domain_destroy()` in standard Qubes/libvirt/libxl shutdown (`tools/libs/light/libxl_domain.c:1247`, `libxl_pci.c:2172`), which normally closes the window unless `xc_deassign_device()` fails (`libxl_pci.c:2172-2175, 2195` swallows the error) or `domain_kill()` is called directly. Whether a guest can force `xc_deassign_device()` to fail under Qubes defaults is `unknown`.

### Ratings
- `defect: high` — Unambiguous hypervisor lifecycle/ordering violation inside `domain_kill()`: Xen releases foreign page/type references and grant active flags in `gnttab_release_mappings()` before detaching/quarantining PCI devices (`pci_release_devices()`) or tearing down IOMMU/P2M mappings (`iommu_free_pgtables()`, `paging_teardown()`), directly contradicting the teardown invariant maintained for `p2m_map_foreign` in `relinquish_p2m_mapping()`.
- `trigger under Qubes defaults: low` — Standard Qubes/libvirt/libxl teardown calls `libxl__device_pci_destroy_all()` -> `xc_deassign_device()` before `xc_domain_destroy()`, so reaching `domain_kill()` with a live assigned PCI device requires either `xc_deassign_device()` failing (whose error `libxl_pci.c:2172-2175, 2195` ignores) or a direct `xc_domain_destroy()` path.
