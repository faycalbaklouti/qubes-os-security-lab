# Findings — X43-0032 (`xen/arch/x86/hvm/grant_table.c:1-76`, tree `r43`)

## LEAD X43-0032-01 | xen/arch/x86/hvm/grant_table.c:29 | create_grant_p2m_mapping leaves live P2M grant entry after partial p2m_add_page failure

### Path from attacker to the line
1. Attacker in an HVM or PVH guest (or HVM driver domain `sys-net` / `sys-usb`) invokes hypercall `__HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref, ...)` -> `do_grant_table_op()` (`xen/common/grant_table.c:3718-3731`) or `compat_grant_table_op()` (`xen/common/compat/grant_table.c:63-91`).
2. `gnttab_map_grant_ref()` (`xen/common/grant_table.c:1384-1405`) copies `struct gnttab_map_grant_ref op` from the guest (`1395`) and calls `map_grant_ref(&op)` (`1398`).
3. `map_grant_ref()` (`xen/common/grant_table.c:1002-1381`) resolves the granting domain `rd` and grant frame `mfn` (`1044-1153`), acquires page reference `refcnt` (`1147`/`1153`) and writable type reference `typecnt` if `gnttab_host_mapping_get_page_type` holds (`1213-1220`), and calls `create_grant_host_mapping(op->host_addr, mfn, op->flags, 0)` (`1222`) while `host_map_created` is still `false` (`1013`).
4. `create_grant_host_mapping()` (`xen/arch/x86/include/asm/grant_table.h:17-24`) dispatches `paging_mode_external(current->domain)` to `create_grant_p2m_mapping()` (`xen/arch/x86/hvm/grant_table.c:15-35`).
5. `create_grant_p2m_mapping()` calls `p2m_add_page(current->domain, _gfn(addr >> PAGE_SHIFT), frame, PAGE_ORDER_4K, p2mt)` (`hvm/grant_table.c:29-30`), which calls `p2m_set_entry()` (`xen/arch/x86/mm/p2m.c:740`) -> `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:792-1002`) on Intel or `p2m_pt_set_entry()` (`xen/arch/x86/mm/p2m-pt.c:565-766`) on AMD.

### What the attacker controls and what goes wrong
The attacker controls `op->host_addr` (`addr`), `op->flags` (`GNTMAP_host_map` with optional `GNTMAP_readonly`), and the target GFN's prior state (plus paging-pool pressure when `altp2m` is active).

`xen/arch/x86/hvm/grant_table.c:29-35`:
```c
    rc = p2m_add_page(current->domain, _gfn(addr >> PAGE_SHIFT),
                      frame, PAGE_ORDER_4K, p2mt);
    if ( rc )
        return GNTST_general_error;
    else
        return GNTST_okay;
```

`xen/common/grant_table.c:1222-1226, 1336-1348`:
```c
            rc = create_grant_host_mapping(op->host_addr, mfn, op->flags, 0);
            if ( rc != GNTST_okay )
                goto undo_out;

            host_map_created = true;
...
 undo_out:
    if ( host_map_created )
    {
        replace_grant_host_mapping(op->host_addr, mfn, 0, op->flags);
        gnttab_flush_tlb(ld);
    }

    while ( typecnt-- )
        put_page_type(pg);

    while ( refcnt-- )
        put_page(pg);
```

Both x86 HAP P2M backends write the leaf `p2m_grant_map_rw`/`p2m_grant_map_ro` entry into the live host P2M before performing post-write operations that can fail and return a non-zero error code without rolling back the host P2M entry:

- **Intel EPT (`xen/arch/x86/mm/p2m-ept.c:953-999`):** `atomic_write_ept_entry()` succeeds (`entry_written = 1`, line 958), after which `iommu_iotlb_flush()` (`975`), `iommu_legacy_map()` (`981`, when `need_iommu_pt_sync(d)` is true), or `p2m_altp2m_propagate_change()` (`996` -> `xen/arch/x86/mm/altp2m.c:614`) can return non-zero (`-ENOMEM` in `p2m_altp2m_propagate_change()` when splitting an altp2m superpage exhausts the domain's paging pool, **without** calling `domain_crash(d)`).
- **AMD NPT (`xen/arch/x86/mm/p2m-pt.c:701, 748-753`):** `write_p2m_entry()` writes the live NPT entry (`701`), after which `iommu_legacy_map()` (`751`, always invoked for PCI-passthrough domains on AMD because `xen/drivers/passthrough/amd/iommu_init.c:1496` clears `iommu_hap_pt_share`) can return non-zero (`-EFAULT` from `amd_iommu_map_page()` at `xen/drivers/passthrough/amd/iommu_map.c:451-458` if `dfn >> (9 * hd->arch.amd.paging_mode) != 0` or `iommu_alloc_pgtable()` fails).
- **`p2m_add_page()` (`xen/arch/x86/mm/p2m.c:753-780`):** explicitly anticipates partial failure (*"The operation may have partially succeeded"*) but does not remove the installed `p2m_grant_map_*` entry (skipping M2P cleanup because `!p2m_is_grant(t)` is false at line 769) and returns `rc`.
- **`create_grant_p2m_mapping()` (`hvm/grant_table.c:31-32`):** returns `GNTST_general_error` without removing the installed P2M entry, so `map_grant_ref()` enters `undo_out` with `host_map_created == false`, skips `replace_grant_host_mapping()`, and releases `put_page_type(pg)`, `put_page(pg)`, and `act->pin`.

Consequences:
- (`shown`) A live `p2m_grant_map_rw` or `p2m_grant_map_ro` entry pointing to the granting domain's `frame` remains in `current->domain`'s host P2M after `map_grant_ref` has released `typecnt`, `refcnt`, and `act->pin` and returned `GNTST_general_error`.
- (`shown`) When triggered via `p2m_altp2m_propagate_change()` returning `-ENOMEM`, `domain_crash(d)` is not called: the calling domain continues executing with an unreferenced read/write host-P2M mapping to the grantor's frame (`inferred`: once the grantor frees the frame, the caller retains access to a reallocated page belonging to another domain or Xen).
- (`shown`) When triggered via `iommu_legacy_map()` or `iommu_iotlb_flush()` failure on a non-hardware domain, `iommu_map()` / `amd_iommu_map_page()` / `iommu_iotlb_flush()` call `domain_crash(d)`, which invokes `domain_shutdown(d, SHUTDOWN_crash)` -> `vcpu_pause_nosync(v)` (`xen/common/domain.c:1114`). (`inferred`) Because `vcpu_pause_nosync()` is asynchronous, sibling vCPUs of a multi-vCPU driver domain have a brief race window with the unreferenced NPT/EPT mapping before taking the pause IPI.

### Preconditions under Qubes defaults and what could not be established
- **Domain type:** HVM or PVH guest (or HVM driver domain `sys-net`/`sys-usb`) mapping a valid grant offered by another domain `rd` (XSM is disabled in `r43/xen/.config`; dummy `xsm_grant_mapref` allows mapping an offered grant).
- **`altp2m` path (no `domain_crash`):** requires `HVM_PARAM_ALTP2M != XEN_ALTP2M_disabled` (`altp2m_active(d) == true`). Disabled under Qubes defaults; guests cannot enable it (`xen/arch/x86/hvm/hvm.c:4192,4326`).
- **IOMMU sync path (`need_iommu_pt_sync(d)`):** requires PCI passthrough (`sys-net` / `sys-usb`, which are HVM driver domains with 2 vCPUs by default) plus either AMD-Vi (always `need_iommu_pt_sync` via `clear_iommu_hap_pt_share()`) or Intel VT-d with non-shared EPT (`!vtd_ept_page_compatible(iommu)` or `iommu=no-sharept`). Triggering `amd_iommu_map_page` via GFN width additionally requires `domain_max_paddr_bits(d) <= 39` (`hd->arch.amd.paging_mode == 3`, 27-bit DFN vs 36-bit NPT GFN); otherwise triggering requires host domheap exhaustion (`iommu_alloc_pgtable` returning `NULL`) or a VT-d IOTLB flush hardware error.
- **Not established from source alone:** whether any Qubes-supported AMD hardware sets `hap_paddr_bits <= 39` (modern Zen CPUs use 48 bits -> 4-level IOMMU matching NPT), and whether any Qubes installation sets `iommu=no-sharept` in GRUB config (not found in inspected `qubes-vmm-xen`/`qubes-core-admin` repos).

### Decisive observation for a lab test
In an HVM domain with `altp2m` enabled (non-default configuration) where an altp2m superpage split fails with `-ENOMEM`, or an AMD HVM driver domain where `amd_iommu_map_page` fails on a high GFN / OOM: observe `GNTTABOP_map_grant_ref` returning `op.status == GNTST_general_error` and the grantor's grant status/active pin returning to 0 (page reference dropped), while the host P2M entry at `op.host_addr >> PAGE_SHIFT` still resolves to `(frame, p2m_grant_map_rw)` (e.g., observable via hypervisor diagnostics / guest read-write access to the GFN without an EPT/NPT violation).

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, `QubesOS/xen` `dev-qubes`):** `git log -L 15,35:xen/arch/x86/hvm/grant_table.c` shows `create_grant_p2m_mapping` has been unchanged since `fa4b4fa61d` (2022-04-07, `x86/P2M: introduce p2m_{add,remove}_page()`). `HEAD:xen/arch/x86/hvm/grant_table.c` has identical `create_grant_p2m_mapping` code, and `ept_set_entry` / `p2m_pt_set_entry` / `p2m_add_page` keep the same post-write error behavior.
- **`xsa-history.tsv`:** lists `XSA-234` and `XSA-543` for `xen/arch/x86/hvm/grant_table.c`; both address `replace_grant_p2m_mapping`, not `create_grant_p2m_mapping`.
- **Tracker (`/srv/qubes-lab/tracker`):** already reported on `r44` as `X44-0092-01` (`/srv/qubes-lab/tracker/work/XF44-0092/FINDINGS.md:3`, `create_grant_p2m_mapping leaves P2M entry installed on partial p2m_add_page failure`) and verified in `/srv/qubes-lab/tracker/work/XV-010/VERIFY.md:12` as `code-note` (real error-path defect, not reachable without `domain_crash` under Qubes defaults).

### Comparison with the other tree (`r44`)
`r44` (`/srv/lanes/xenwave/trees/r44/xen/arch/x86/hvm/grant_table.c:15-35`) has byte-identical `create_grant_p2m_mapping`, and `r44`'s `p2m-ept.c:984,999` and `p2m-pt.c:750` have the same post-write `iommu_legacy_map` and `p2m_altp2m_propagate_change` error returns. (The only difference in `xen/arch/x86/hvm/grant_table.c` between `r43` and `r44` is `replace_grant_p2m_mapping`: `r43` has Qubes patch `0510-xsa543.patch` applied, whereas `r44` does not.)

### Variants
Ran:
- `xenidx.py similar r43:xen/arch/x86/hvm/grant_table.c:create_grant_p2m_mapping -k 15`
- `xenidx.py query --tree r43 'p2m_add_page or p2m_set_entry returns error after writing p2m entry leaving mapping in place without rollback' -k 15`

Hits checked:
- `p2m_add_foreign()` (`xen/arch/x86/mm/p2m.c:1876-1983`) -> `set_foreign_p2m_entry()` (`1150-1157`) -> `set_typed_p2m_entry()` (`1036-1147`): unlike `p2m_grant_map_*`, `p2m_entry_modify()` (`asm/p2m.h:1047-1059`) takes its own page reference on `p2m_map_foreign` when writing the leaf entry, and `arch_acquire_resource_check()` (`p2m-basic.c:223-225`) forbids `altp2m`, so a partial failure does not leave an unreferenced foreign mapping.
- `xenmem_add_to_physmap_one()` (`p2m.c:1985-2130`) / `guest_physmap_add_page()` (`physmap.c:53`): map the domain's own RAM or grant-table frames, not foreign grant-pinned frames.
- `set_identity_p2m_entry()` (`physmap.c:67-80`), `set_mmio_p2m_entry()` (`p2m.c:1159-1169`), `clear_mmio_p2m_entry()` (`p2m.c:1178-1218`): map MMIO/identity frames without foreign RAM page refcounts.
- `set_shared_p2m_entry()` (`p2m.c:1302-1337`): not built (`CONFIG_MEM_SHARING` is unset in `r43/xen/.config`).
- `create_grant_pv_mapping()` (`xen/arch/x86/pv/grant_table.c:36-125`): PV path does not use `p2m_add_page`; IOMMU mapping occurs in `map_grant_ref` (`grant_table.c:1246-1315`) after `host_map_created = true`, which rolls back via `replace_grant_host_mapping()`.
- `replace_grant_p2m_mapping()` (`hvm/grant_table.c:37-66`): on `p2m_remove_page` failure returns `GNTST_general_error`, causing `unmap_common` to keep references rather than drop them.

### Optional features, modes, and parameters
- `CONFIG_HVM` / `CONFIG_GRANT_TABLE`: enabled (`=y`) in `r43/xen/.config`; guest cannot change.
- `CONFIG_XSM`: unset in `r43/xen/.config` (dummy policy); guest cannot change.
- `altp2m` (`HVM_PARAM_ALTP2M`, `XEN_DOMCTL_ALTP2M_*`): default `LIBXL_ALTP2M_MODE_DISABLED` (`tools/libs/light/libxl_create.c:759`, `libxl_x86.c:815-818`), not enabled by `qubes-core-admin`; guest cannot enable it (`xen/arch/x86/hvm/hvm.c:4192,4326`).
- `iommu_hap_pt_share` (`need_iommu_pt_sync`): on AMD, always disabled by Xen (`xen/drivers/passthrough/amd/iommu_init.c:1496`), so `need_iommu_pt_sync(d)` is always true for AMD PCI-passthrough domains (`sys-net`/`sys-usb`); on Intel VT-d, default `true` in Xen (`xen/drivers/passthrough/iommu.c:61`) unless hardware fails `vtd_ept_page_compatible()` (`vtd/iommu.c:2722-2723`) or Xen cmdline sets `iommu=no-sharept` (Qubes GRUB/installer cmdline default: `unknown` from inspected repos); guest cannot change.
- AMD `hd->arch.amd.paging_mode` (`domain_max_paddr_bits(d)`): derived from host `hap_paddr_bits` (`xen/arch/x86/domain.c:2610`, `amd/pci_amd_iommu.c:372-382`); `unknown` whether any Qubes AMD host has `hap_paddr_bits <= 39`; guest cannot change.

### Ratings
- `defect: high` — `create_grant_p2m_mapping()` breaks `map_grant_ref()`'s error-path contract by returning `GNTST_general_error` without rolling back a host P2M grant entry written before a post-write `p2m_set_entry()` failure, leaving a live unreferenced `p2m_grant_map_rw/ro` entry after `put_page()` and `put_page_type()` run.
- `trigger under Qubes defaults: low` — `altp2m` (the crash-free trigger) is disabled by default and guest-inaccessible; under Qubes defaults, post-write failures only arise on IOMMU sync/IOTLB errors (domheap OOM, hardware flush error, or <=39-bit AMD `hap_paddr_bits`), all of which invoke `domain_crash(d)` and leave at most a brief async `vcpu_pause_nosync` race window.
