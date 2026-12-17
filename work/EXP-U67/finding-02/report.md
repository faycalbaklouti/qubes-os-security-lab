# EXP-U67-02: `domain_kill()` releases foreign grant references in `gnttab_release_mappings()` before `pci_release_devices()` and `iommu_free_pgtables()`

## Security Grounds

1. **Attacker and control:** A malicious guest domain `D` (HVM, PVH, or PV with IOMMU) that has both (a) an assigned DMA-capable PCI device and (b) active writable foreign grant mappings (`GNTMAP_host_map` on HVM/PVH, or `GNTMAP_device_map` on PV) to pages owned by another domain `V` (for example, a frontend qube or dom0). Domain `D` controls its assigned PCI device's DMA engine (so DMA continues asynchronously even after `domain_pause(D)` stops `D`'s vCPUs) and can inflate its `maptrack` / event-channel tables to stretch preemption continuations during `domain_kill(D)`.
2. **Boundary crossed:** Dying PCI-passthrough domain `D` -> granting victim domain `V` (or any third domain / Xen heap consumer that receives `V`'s released page), breaking cross-domain DMA memory isolation (DMA use-after-free).
3. **Precondition:** `XEN_DOMCTL_destroydomain` (`domain_kill(D)`) executes while `D` still has an assigned PCI device (`!list_empty(&D->pdev_list)`).
   - **Normal Qubes OS / `libxl` shutdown path (mitigated in standard flow):** `libxl__destroy_domid()` (`tools/libs/light/libxl_domain.c:1245`) calls `libxl__device_pci_destroy_all()` -> `pci_remove_detached()` -> `xc_deassign_device()` **before** `xc_domain_destroy()`. Under normal Qubes OS shutdown, devices are deassigned before `domain_kill()` runs.
   - **Reachable failure / non-libxl paths:**
     1. In `tools/libs/light/libxl_pci.c:2328-2352` (`pci_remove_detached`), if `xc_deassign_device()` returns an error, `libxl` logs `"xc_deassign_device failed"` **and then unconditionally overwrites `rc = 0` at line 2352**, allowing `libxl__destroy_domid()` to proceed directly into `xc_domain_destroy()` with the PCI device still assigned to `D`.
     2. Any toolstack or error-recovery path calling `XEN_DOMCTL_destroydomain` (`xc_domain_destroy()`) directly on a domain with assigned PCI devices (e.g., domain-creation failure cleanup, Xen hypervisor self-contained teardown contract, or non-libxl toolstacks).
   - **Affects all current Xen versions:** Xen 4.19.6-9 (Qubes R4.3), upstream `stable-4.19` (`f671f965a5`), Xen `4.22.0` (`d45d5687f1`), `stable-4.22` (`59e7e39179`), and `staging` (`bc0508cfb9`), on both x86 and Arm (`xen/arch/arm/domain.c:1102-1104`).
4. **What was shown (evidence tier: full source & git-history analysis across all 4 Xen trees + `libxl`; active DMA UAF exploit not executed in this lane):**
   - Exact code-path and lock/refcount trace across `xen/common/domain.c`, `xen/common/grant_table.c`, `xen/arch/x86/domain.c`, `xen/arch/x86/include/asm/grant_table.h`, `xen/arch/arm/domain.c`, and `tools/libs/light/libxl_pci.c` confirming the teardown ordering inversion on `4.19.6-9`, `4.22.0`, `stable-4.22`, and `staging`.
   - Git history trace showing that originally (commit `db74dfce1649`, 2005) `gnttab_release_mappings(d)` ran **after** `domain_relinquish_resources(d)`, and commit `b1ee10be5625` (2021, XSA-380) moved `gnttab_release_mappings(d)` into `domain_teardown(d)` (`PROG_gnttab_mappings`) ahead of `evtchn_destroy(d)` and `domain_relinquish_resources(d)` with explicit hypercall preemption continuations.
   - Nested-KVM Intel VT-d environment on `aws` (`boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, `ksm=0`) verified `iommu_hap_pt_share` enabled on `4.19.6-9` (`virt_caps: ... hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`) with virtual PCI DMA device `0000:00:03.0` (`0x1234:0x11e8`).
   - **Honest scope note:** No live DMA UAF exploit was run in this lane. Because normal `libxl`/`qvm-shutdown` calls `xc_deassign_device()` before `xc_domain_destroy()` unless deassign fails (where `libxl_pci.c:2352` swallows the error) or `xc_domain_destroy()` is called directly, this requires an error/direct-destroy precondition in Qubes OS (`sec:low` candidate on Xen; handed to independent Claude Opus 5.5 verifier `EXP-U67-ver` for adjudication).

---

## Root Cause Analysis

### 1. Exact Teardown Ordering in `domain_kill()` (Identical Across 4.19.6-9, 4.22.0, `stable-4.22`, and `staging`)

In `xen/common/domain.c` (`4.19.6-9`: lines 1018-1035; `4.22.0`: 1318-1335; `stable-4.22`/`staging`: 1319-1336):

```c
    case DOMDYING_alive:
        domain_pause(d);                /* Stops vCPUs only — does NOT stop PCI DMA */
        d->is_dying = DOMDYING_dying;
        ...
    case DOMDYING_dying:
        rc = domain_teardown(d);        /* STEP 1: calls gnttab_release_mappings(d) FIRST */
        if ( rc )
            break;
        rc = evtchn_destroy(d);         /* STEP 2: preemptible loop over event channels */
        if ( rc )
            break;
        rc = domain_relinquish_resources(d); /* STEP 3: calls pci_release_devices(d) & iommu_free_pgtables(d) */
        if ( rc != 0 )
            break;
```

Inside `domain_teardown(d)` (`4.19.6-9`: lines 459-478; `4.22.0`: 711-730; `stable-4.22`/`staging`: 712-731):
- `PROG_gnttab_mappings` calls `gnttab_release_mappings(d)` as the very first teardown action.
- Then `vcpu_teardown(v)` runs for every vCPU, and `arch_domain_teardown(d)` runs.

Inside `domain_relinquish_resources(d)` (`xen/arch/x86/domain.c`: `4.19.6-9`: lines 2416-2459; `4.22.0`: 2482-2525; `stable-4.22`: 2526-2569; `staging`: 2537-2580):
- `case 0:` calls `pci_release_devices(d)` (which calls `deassign_device()` to detach devices from `d`'s IOMMU domain and quarantine them).
- `PROG_iommu_pagetables:` calls `iommu_free_pgtables(d)`.
- `PROG_mappings:` calls `relinquish_p2m_mapping(d)` (which tears down EPT/NPT entries including `p2m_grant_map_rw`/`p2m_grant_map_ro`).
- On Arm (`xen/arch/arm/domain.c:1071` on 4.19, `1104` on 4.22, `1102` on staging), `pci_release_devices(d)` also runs inside `domain_relinquish_resources(d)` strictly **after** `domain_teardown(d)` -> `gnttab_release_mappings(d)`.

### 2. What `gnttab_release_mappings(d)` Releases While IOMMU Mappings Are Still Live

In `xen/common/grant_table.c` (`4.19.6-9`: lines 3880-4020; `4.22.0`: 3891-4031; `stable-4.22`/`staging`: 3900-4040):

- **HVM / PVH (`paging_mode_external(d) == true`):**
  - On x86, `gnttab_release_host_mappings(d)` is defined as `paging_mode_external(d)` (`xen/arch/x86/include/asm/grant_table.h:70`, and unconditionally `true` on Arm at `xen/arch/arm/include/asm/grant_table.h:34-36`).
  - Therefore, for every `GNTMAP_host_map` entry in `d`'s maptrack table, `gnttab_release_mappings(d)` immediately executes:
    - `put_page_type(pg)` (if `gnttab_host_mapping_get_page_type`) and `put_page(pg)` (`grant_table.c:3965-3966, 3983-3988`).
    - `reduce_status_for_pin(rd, act, status, ...)` (`grant_table.c:3992`), clearing `GTF_reading` and `GTF_writing` in the granting domain `rd`'s shared grant table.
  - **`gnttab_release_mappings(d)` does NOT remove `p2m_grant_map_rw`/`p2m_grant_map_ro` entries from `d`'s EPT/NPT or IOMMU page tables** (nor does it flush the IOTLB). Because `p2m_grant_map_rw` entries are installed with `IOMMUF_readable | IOMMUF_writable` (either via shared EPT when `iommu_use_hap_pt(d)` is active, or via `iommu_legacy_map` when `need_iommu_pt_sync(d)` is active), the assigned PCI device retains full hardware DMA read/write access to `pg`.
- **PV with IOMMU (`!paging_mode_translate(d) && need_iommu_pt_sync(d)`):**
  - For every `GNTMAP_device_map` entry, `gnttab_release_mappings(d)` immediately executes `put_page(pg)` / `put_page_and_type(pg)` (`grant_table.c:3957-3958, 3975-3976`), clears `GTF_reading | GTF_writing` (`3992`), and deletes `mfn` from `gt->maptrack_tree` (`4011`) **without calling `iommu_legacy_unmap()`**.
  - The 1:1 IOMMU mapping installed by `map_grant_ref()` remains live until `pci_release_devices(d)` and `iommu_free_pgtables(d)` run later in `domain_relinquish_resources(d)`.
- **Why the victim domain can free/reallocate `pg` during the window:**
  - The granting domain `rd` is still alive and running on another pCPU.
  - As soon as `gnttab_release_mappings(d)` clears `GTF_reading | GTF_writing` and drops `pg`'s foreign reference count, `rd` sees the grant is no longer active and can immediately unshare, repurpose (e.g., as a sensitive page or PV page table after `put_page_type`), or return `pg` to the Xen heap via `XENMEM_decrease_reservation` (where Xen may immediately reallocate `pg` to a third domain or Xen itself).
  - Meanwhile, `domain_kill(d)` can preempt across multiple hypercall continuations inside the remainder of `gnttab_release_mappings(d)` (which iterates up to `max_maptrack_frames * 512` entries and checks `hypercall_preempt_check()` every 32 entries), `vcpu_teardown`, `arch_domain_teardown`, and `evtchn_destroy(d)` before `pci_release_devices(d)` ever detaches `d`'s PCI device or `iommu_free_pgtables(d)` tears down `d`'s IOMMU page tables.

### 3. Compounding `libxl` Bug (`libxl_pci.c:2328-2352`)

In `tools/libs/light/libxl_pci.c:2328-2354` (`pci_remove_detached`, called during `libxl__destroy_domid` -> `libxl__device_pci_destroy_all`):
```c
    if (!isstubdom) {
        rc = xc_deassign_device(CTX->xch, domid, pci_encode_bdf(pci));
        if (rc < 0 && (prs->hvm || errno != ENOSYS))
            LOGED(ERROR, domainid, "xc_deassign_device failed");
    }
    ...
    rc = 0;
out:
    pci_remove_done(egc, prs, rc);
```
Even when `xc_deassign_device()` fails (leaving the PCI device assigned to `domid` in Xen), `pci_remove_detached()` unconditionally resets `rc = 0` at line 2352 instead of propagating the error to `destroy_domid_pci_done()`, so `libxl` proceeds into `xc_domain_destroy()` with the device still assigned.

---

## Affected Versions

| Tree / Release | Commit | `gnttab_release_mappings` (`domain.c`) | `pci_release_devices` (`arch/x86/domain.c`) | Status |
|---|---|---|---|---|
| Qubes R4.3 `4.19.6-9` | `54ee7c511a` + `60777e8` | line 460 (`domain_teardown`) | line 2417 (`domain_relinquish_resources`) | **Affected** |
| Upstream `4.22.0` | `d45d5687f1` | line 712 (`domain_teardown`) | line 2483 (`domain_relinquish_resources`) | **Affected** |
| Upstream `stable-4.22` | `59e7e39179` | line 713 (`domain_teardown`) | line 2527 (`domain_relinquish_resources`) | **Affected** |
| Upstream `staging` | `bc0508cfb9` | line 713 (`domain_teardown`) | line 2538 (`domain_relinquish_resources`) | **Affected** |

---

## Duplicate Check (2026-12-17 UTC)

Checked against live `https://xenbits.xen.org/xsa/` (all 550 advisories through `XSA-552`), `/srv/qubes-lab/tracker/docs/submissions.md`, `advisories/`, `verification/xen-recheck-2026-12-12/`, `JUDGE-QUEUE/{items,claimed,done,held}`, and `GITHUB-SNAPSHOT/INDEX.json`: zero duplicates. (`XSA-380` added preemption to `gnttab_release_mappings` by moving it into `domain_teardown`, which introduced this ordering window; `XSA-535` is about `p2m` page freeing vs flush; `XSA-537` is about `XENMEM_add_to_physmap` / `XEN_DMOP_relocate_memory` IOMMU flushing.)
