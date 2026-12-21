# Findings — Chunk X44-0204 (r44)

## LEAD X44-0204-01 | xen/include/xen/iocap.h:46 | iomem_deny_access() calls memory_type_changed() only when !cache_flush_permitted(d), making EPT memory-type invalidation a dead no-op

### Entry point and call chain
1. `do_domctl()` (`xen/common/domctl.c:315`) handles `case XEN_DOMCTL_iomem_permission:` (`xen/common/domctl.c:399-425`) with `allow == 0`.
2. `xsm_iomem_permission(XSM_PRIV, d, mfn, mfn + nr_mfns - 1, allow)` (`xen/common/domctl.c:409` -> `xen/include/xsm/dummy.h:498-503`) restricts this hypercall to `is_control_domain(current->domain)` (dom0 only).
3. `xen/common/domctl.c:413` acquires `iocaps_double_lock(d, true)` and line 421 calls `iomem_deny_access(d, mfn, mfn + nr_mfns - 1)`.
4. `iomem_deny_access()` (`xen/include/xen/iocap.h:35-49`) removes `[s, e]` from `d->iomem_caps` via `rangeset_remove_range()`, checks `!ret && !is_iommu_enabled(d) && !cache_flush_permitted(d)` (line 40), and calls `memory_type_changed(d)` (line 46).
5. `memory_type_changed()` (`xen/arch/x86/hvm/mtrr.c:789-810`) immediately evaluates `if ( cache_flush_permitted(d) && ... )` (line 791) and returns without calling `p2m_memory_type_changed(d)` or `flush_all(FLUSH_CACHE_EVICT)`.

Other x86 callers of `iomem_deny_access()` are all boot/hwdom-init paths (`xen/arch/x86/dom0_build.c:568-615`, `xen/arch/x86/hvm/io.c:401`, `xen/drivers/passthrough/amd/pci_amd_iommu.c:396`, `xen/drivers/passthrough/vtd/iommu.c:1453`).

### What is controlled and what goes wrong
`iomem_deny_access()` (`xen/include/xen/iocap.h:35-49`):
```c
static inline int iomem_deny_access(struct domain *d, unsigned long s,
                                    unsigned long e)
{
    int ret = rangeset_remove_range(d->iomem_caps, s, e);

    if ( !ret && !is_iommu_enabled(d) && !cache_flush_permitted(d) )
        /*
         * Only flush if the range(s) are empty after this removal and
         * IOMMU is not enabled for the domain, otherwise it makes no
         * difference for effective cache attribute calculation purposes.
         */
        memory_type_changed(d);

    return ret;
}
```

`memory_type_changed()` (`xen/arch/x86/hvm/mtrr.c:789-810`):
```c
void memory_type_changed(struct domain *d)
{
    if ( cache_flush_permitted(d) &&
         d->vcpu && d->vcpu[0] && p2m_memory_type_changed(d) &&
         /*
          * Do the p2m type-change, but skip the cache flush if the domain is
          * not yet running.  The check for creation_finished must strictly be
          * done after the call to p2m_memory_type_changed().
          */
         d->creation_finished &&
         /*
          * The cache flush should be done if either: CPU doesn't have
          * self-snoop in which case there could be aliases left in the cache,
          * or (some) IOMMUs cannot force all DMA device accesses to be
          * snooped.
          */
         (!boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP) ||
          (is_iommu_enabled(d) && !iommu_snoop)) )
    {
        flush_all(FLUSH_CACHE_EVICT);
    }
}
```

`epte_get_entry_emt()` (`xen/arch/x86/mm/p2m-ept.c:508-517`):
```c
    /*
     * Conditional must be kept in sync with the code in
     * {iomem,ioports}_{permit,deny}_access().
     */
    if ( type != p2m_mmio_direct && !is_iommu_enabled(d) &&
         !cache_flush_permitted(d) )
    {
        *ipat = true;
        return X86_MT_WB;
    }
```

- **Contradictory guard skips EPT memory-type invalidation (`shown`):** `iomem_deny_access()` calls `memory_type_changed(d)` only when `!cache_flush_permitted(d)` is true (i.e. `cache_flush_permitted(d)` is false). `memory_type_changed(d)` immediately tests `if ( cache_flush_permitted(d) && ... )` before calling `p2m_memory_type_changed(d)`. Because `!cache_flush_permitted(d)` and `cache_flush_permitted(d)` cannot both hold (barring a concurrent race that re-adds an I/O capability in between, which is the opposite transition), `p2m_memory_type_changed(d)` is never called when revoking the last I/O memory range.
- **Stale non-WB / non-IPAT EPT entries persist after revocation (`shown`):** While an HVM/PVH domain `d` with `!is_iommu_enabled(d)` held an `iomem_caps` range, `cache_flush_permitted(d)` was true, so `epte_get_entry_emt()` populated EPT leaf entries with `ipat = 0` and MTRR-derived memory types (allowing guest PAT/MTRR to use UC/WC). When dom0 revokes the last `iomem_caps` range via `iomem_deny_access()`, Xen intends to transition EPT entries back to forced `X86_MT_WB` with `ipat = true` (`p2m-ept.c:512-517`). Because `p2m_memory_type_changed(d)` never runs, existing EPT entries keep `ipat = 0` and their previous non-WB `emt` values indefinitely (until an unrelated EPT update modifies those GFNs), and on CPUs without `X86_FEATURE_XEN_SELFSNOOP`, `flush_all(FLUSH_CACHE_EVICT)` is also skipped.
- **Guest continues using non-WB cacheability on RAM after I/O access is revoked (`inferred`):** A guest kernel inside that HVM/PVH domain that already established EPT entries with `ipat = 0` (or UC/WC MTRR attributes) while it held temporary `iomem_caps` can continue accessing its RAM with uncached/write-combining attributes via guest PAT even after dom0 revokes all I/O permissions, defeating the cacheability restriction documented at `p2m-ept.c:508-517`.
- **Secondary observation (`shown`):** Unlike `iomem_permit_access()` (`iocap.h:21`, which captures `bool flush = cache_flush_permitted(d)` before adding the range), `iomem_deny_access()` does not record whether `cache_flush_permitted(d)` was true before `rangeset_remove_range()`, so calling `p2m_memory_type_changed(d)` directly without capturing the pre-removal state would also trigger unnecessary EPT invalidation when removing a range from an already-empty rangeset.

### Preconditions under Qubes defaults
- Requires Intel EPT (on AMD NPT, `p2m_memory_type_changed` is a no-op / no `ipat` equivalent, see `p2m-ept.c:552-554`).
- Requires a running HVM or PVH domain `d` with `!is_iommu_enabled(d)` (`XEN_DOMCTL_CDF_iommu` not set).
- Requires dom0 (trusted control domain, `XSM_PRIV`) to grant an `iomem_caps` range to `d` via `XEN_DOMCTL_iomem_permission(allow=1)` and later revoke the last remaining range via `XEN_DOMCTL_iomem_permission(allow=0)` while `d` has no remaining `ioport_caps` and no assigned PCI devices (`!has_arch_pdevs(d)`).
- Under Qubes OS defaults, XSM is disabled (dummy policy enforces `XSM_PRIV` = dom0 only for `XEN_DOMCTL_iomem_permission`). No untrusted guest, stub domain, or driver domain can invoke `iomem_deny_access()` directly. Furthermore, PCI-passthrough HVM driver domains (`sys-net`, `sys-usb`) have IOMMU enabled (`is_iommu_enabled(d) == true`), and standard PVH AppVMs / non-PCI HVM qubes are not granted and revoked `iomem_caps` ranges by Qubes's default libvirt XML.
- Could not establish whether any non-default Qubes workflow (e.g. custom libvirt `iomem`/`ioport` entries or PCI passthrough on a host with IOMMU disabled) dynamically grants and revokes `iomem_caps` on a running non-IOMMU HVM domain.

### Decisive observation for a lab test
On an Intel EPT host, create a running HVM domain with IOMMU disabled (`is_iommu_enabled(d) == false`), grant it a single I/O memory page via `xc_domain_iomem_permission(..., allow=1)`, have the guest fault in a RAM GFN under a non-WB MTRR (or inspect the EPT entry to verify `ipat == 0` / non-WB `emt`), and then revoke that range with `xc_domain_iomem_permission(..., allow=0)`. Observe whether `ept_memory_type_changed()` / `p2m_memory_type_changed()` is invoked and whether the existing EPT leaf entry's `ipat` bit remains `0` (and its `emt` remains non-WB) instead of being invalidated and recalculated to `ipat = 1, emt = WB` on the next guest access.

### Duplicate search
- **Newest upstream Xen (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, dev-qubes / 4.23-unstable):**
  - `git log -L 35,49:xen/include/xen/iocap.h` shows `iomem_deny_access()` was introduced in commit `c4e5cc2ccc5b` (`x86/ept: limit calls to memory_type_changed()`, 2022-09-29) and is unchanged at HEAD `119f9b8f47`.
  - `xen/arch/x86/hvm/mtrr.c:789-810` at HEAD `119f9b8f47` still has `if ( cache_flush_permitted(d) && d->vcpu && d->vcpu[0] && p2m_memory_type_changed(d) && ... )`. The bug is **not fixed** upstream.
- **`xsa-history.tsv`:** lists `XSA-46` (`545607eb3cfe`, host-IRQ caps) and `XSA-492` (`960713dfd4a4`, `iocaps_double_lock` in `domctl.c`) for `xen/include/xen/iocap.h`; neither addresses this bug.
- **Tracker grep (`/srv/qubes-lab/tracker`):** grep for `iomem_deny_access`, `ioports_deny_access`, `memory_type_changed`, and `cache_flush_permitted` returned zero existing advisories, leads, or issues for this defect (matches were only `XV-004` on `hvmemul_cache_op`, `EXP-U67` on `GNTTABOP_cache_flush`, `XF44-0111` on `get_page_from_l1e`, and mailing-list index lines for unrelated ARM off-by-one and 2025 cache-flush refactor patches).

### Comparison with r43
**Present in r43 as well.**
- `/srv/lanes/xenwave/trees/r43/xen/include/xen/iocap.h` is byte-identical to `r44` (`diff -u` is empty).
- `/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/mtrr.c:779-787` has:
  ```c
  void memory_type_changed(struct domain *d)
  {
      if ( (is_iommu_enabled(d) || cache_flush_permitted(d)) &&
           d->vcpu && d->vcpu[0] )
      {
          p2m_memory_type_changed(d);
          flush_all(FLUSH_CACHE);
      }
  }
  ```
  Here `!is_iommu_enabled(d) && !cache_flush_permitted(d)` in `iomem_deny_access()` is the exact logical negation of `(is_iommu_enabled(d) || cache_flush_permitted(d))`, so `memory_type_changed(d)` was equally a dead no-op in `r43`.
- `/srv/lanes/xenwave/trees/r43/xen/arch/x86/include/asm/iocap.h:38-48` (`ioports_deny_access()`) has the identical bug in `r43`.

### Variants checked (`xenidx.py`)
1. `xenidx.py similar r44:xen/include/xen/iocap.h:iomem_deny_access -k 15`:
   - `#2 (0.9484) xen/arch/x86/include/asm/iocap.h:ioports_deny_access (38-48)`: **Confirmed identical variant (outside chunk X44-0204).** Removes `[s, e]` from `d->arch.ioport_caps`, then checks `if ( !ret && !is_iommu_enabled(d) && !cache_flush_permitted(d) ) memory_type_changed(d);` (lines 43-45). Exact same contradiction with `mtrr.c:791`.
   - `#3 (0.9247) xen/include/xen/iocap.h:iomem_permit_access (18-33)`: **Not affected.** Captures `bool flush = cache_flush_permitted(d)` before `rangeset_add_range()`, so `cache_flush_permitted(d)` is `true` when `memory_type_changed(d)` executes.
   - `#4 (0.8843) xen/arch/x86/include/asm/iocap.h:ioports_permit_access (25-36)`: **Not affected.** Same pre-add snapshot pattern as `iomem_permit_access()`.
   - `#5 (0.8318) xen/drivers/passthrough/x86/iommu.c:map_subtract_iomemcap (326-340)`: **Not affected.** `__hwdom_init` helper subtracting from a local rangeset during dom0 IOMMU setup.
   - `#6-15` (`xsm_iomem_permission`, `dom0_setup_permissions`, `vpci_mmcfg_deny_access`, `xsm_iomem_mapping`, `arch_iommu_use_permitted`, `handle_iomem_range`, `do_domctl`, `xatp_permission_check`): permission checks or setup callers, not memory-type flush helpers.
2. `xenidx.py query --tree r44 "revoke IO capability or remove rangeset and flush memory type cache attributes when cache_flush_permitted becomes false" -k 15`:
   - `#3 (0.7546) xen/arch/x86/hvm/mtrr.c:hvm_set_mem_pinned_cacheattr (580-696)`: **Not affected (demonstrates the intended workaround).** Lines 690-693 explicitly call `p2m_memory_type_changed(d)` directly when `!flush` (`if ( flush ) memory_type_changed(d); else if ( d->vcpu && d->vcpu[0] ) p2m_memory_type_changed(d);`).
   - `#4 (0.7478) xen/arch/x86/hvm/mtrr.c:memory_type_changed (789-810)`: the callee imposing `if ( cache_flush_permitted(d) && ... )`.
   - Other hits (`_cache_flush`, `hvmemul_cache_op`, `cache_op`, `hvcall_flush*`, `svm_wbinvd_intercept`, `cache_flush`, `iommu_flush_all`, `gnttab_cache_flush`): cache-flush operations gated on `cache_flush_permitted(d)`, not capability revocation paths.

### Optional features, modes, and parameters (Qubes defaults)
- **IOMMU disabled for the target HVM/PVH domain (`!is_iommu_enabled(d)`):** Controlled by `XEN_DOMCTL_CDF_iommu` in `tools/libs/light/libxl_create.c:691-692,1220-1245`. When `d_config->num_pcidevs || d_config->num_dtdevs` is non-zero, `libxl` sets `c_info->passthrough = LIBXL_PASSTHROUGH_ENABLED` (`XEN_DOMCTL_CDF_iommu` set, so `is_iommu_enabled(d) == true`). For domains without PCI devices, `c_info->passthrough` defaults to `LIBXL_PASSTHROUGH_DISABLED` (`is_iommu_enabled(d) == false`). Guest cannot change it.
- **Explicit `iomem` / `ioport` ranges (`XEN_DOMCTL_iomem_permission`):** Granted/revoked only by dom0 (`libxl_create.c:1773,1804` or `libxl_pci.c:1352,1362,2099,2107,2455-2548`). In `qubes-core-admin/templates/libvirt/xen.xml`, Qubes does not emit explicit `<iomem>`/`<ioport>` ranges for non-PCI domains by default; PCI-attached domains go through `libxl_pci.c` with IOMMU enabled. Guest cannot change it.
- **Intel EPT (`p2m-ept.c`):** Used by default on Intel x86_64 hardware in Qubes OS for HVM/PVH domains (`CONFIG_HVM=y`). Guest cannot change it.
- **XSM (`CONFIG_XSM`):** Disabled in Qubes `xen/.config` (`# CONFIG_XSM is not set`), so `xen/include/xsm/dummy.h` applies (`XSM_PRIV` = dom0 only). Guest cannot change it.

### Ratings
- `defect: high` — The guard in `xen/include/xen/iocap.h:40` (`!cache_flush_permitted(d)`) directly contradicts the guard at the top of `memory_type_changed()` (`xen/arch/x86/hvm/mtrr.c:791`, `cache_flush_permitted(d)`), making the EPT memory-type invalidation in `iomem_deny_access()` (and `ioports_deny_access()` in `xen/arch/x86/include/asm/iocap.h:43-45`) provably dead code across r43, r44, and upstream 4.23-unstable.
- `trigger under Qubes defaults: low` — `iomem_deny_access()` is reachable only by dom0 (`XSM_PRIV`) or boot/hwdom-init code (never directly by an untrusted guest, stub domain, or driver domain), and under Qubes OS defaults PCI-passthrough HVM driver domains run with IOMMU enabled (`is_iommu_enabled(d) == true`) while non-IOMMU HVM/PVH qubes do not receive and later lose `iomem_caps`/`ioport_caps` ranges.
