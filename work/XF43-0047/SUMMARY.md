# Summary — XF43-0047 (chunk `X43-0047`, tree `r43`, `xen/common/memory.c:1395-2007`)

## Counts

| Metric | Count |
|---|---:|
| Functions in chunk | 6 |
| `clean` | 5 (`clear_domain_page`, `copy_domain_page`, `destroy_ring_for_helper`, `check_get_page_from_gfn`, `prepare_ring_for_helper`) |
| `lead` | 1 (`do_memory_op`, producing 3 distinct leads) |
| `unreachable` | 0 |
| `not-built` | 0 |
| Leads in `FINDINGS.md` | 3 (2 new, 1 duplicate of an existing tracker/RFC item) |

## Leads by Confidence

1. **`X43-0047-01`** (`xen/common/memory.c:1641`, `defect: high`, `trigger under Qubes defaults: high`, **new**): `XENMEM_remove_from_physmap` calls `get_page_from_gfn()` (which drops the P2M lock) and then `guest_physmap_remove_page()` -> `p2m_remove_entry()` unlocked. In `r43` (Xen 4.19.6-9, Qubes OS 4.3.2), `p2m_remove_entry()` (`xen/arch/x86/mm/p2m.c:540`) is missing upstream commit `b04114ae2d` (Xen 4.21+ / `r44`, never issued as an XSA and never backported to Xen 4.19). Any default 2-vCPU PVH/HVM qube or PCI driver domain (`sys-net`/`sys-usb`) can race `XENMEM_remove_from_physmap` against `XENMEM_add_to_physmap(XENMAPSPACE_gmfn)` to clear `M2P[mfn] = INVALID_M2P_ENTRY` on a still-mapped page, and then call `XENMEM_exchange` so Xen executes `free_domheap_page(mfn)` after asynchronous `domain_crash(d)` (`vcpu_pause_nosync`) while `P2M[G2] -> mfn` remains live in EPT/NPT and IOMMU (with non-crashing Xen heap UAF under non-default `gnttab=max-ver:2`), or race against `GNTTABOP_map_grant_ref` / PoD to overwrite active grant or PoD P2M entries. In `r44` and upstream `HEAD`, `b04114ae2d` closes the M2P/PoD/cross-domain grant cases, but `XENMEM_remove_from_physmap` remains unlocked and still allows clobbering a same-MFN self-grant `p2m_grant_map_rw` entry.
2. **`X43-0047-02`** (`xen/common/memory.c:1838`, `defect: high`, `trigger under Qubes defaults: high`, **new**): `XENMEM_reserved_device_memory_map` (and its 32-bit compat copy at `xen/common/compat/memory.c:382-407`) completely lacks any privilege or XSM check despite being a `#if defined(__XEN__) || defined(__XEN_TOOLS__)` toolstack-only hypercall. Any unprivileged HVM, PVH, PV stub, or driver domain under Qubes defaults can read all host IOMMU RMRR / IVRS Unity Map and exclusion physical address ranges and probe host PCI SBDFs (Intel VT-d and AMD-Vi), and on AMD-Vi hosts can repeatedly drive `amd_iommu_get_reserved_device_memory()`'s unpreempted loop over `ivrs_bdf_entries` (up to 65,536 iterations) acquiring global `pcidevs_lock()` and scanning `alldevs_list`. Present unfixed in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`).
3. **`X43-0047-03`** (`xen/common/memory.c:1434`, `defect: medium`, `trigger under Qubes defaults: high`, **duplicate of `proofs/xenproject__xen__pod-order-and-chunk` / `EXP-U4-04` / `X44-0122-06`**): `XENMEM_populate_physmap` allows a PV64 stub domain targeting its non-PCI HVM qube to pass `XENMEMF_populate_on_demand` with only `XSM_TARGET`, bypassing `XSM_PRIV` and `max_order()` up to `MAX_ORDER` (`18`) and running up to 262,144 unpreempted `mark_populate_on_demand(..., 0)` calls in `guest_physmap_mark_populate_on_demand()`. Already covered by `EXP-U4-04` (`https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00937.html`); recorded for chunk completeness only and not for resubmission.

## Notes on `scope.tsv` and Other Clean Functions

- `scope.tsv` reachability note correction: PoD is not fully unreachable under Qubes defaults because a compromised PV64 stub domain can invoke `XENMEM_populate_physmap` with `XENMEMF_populate_on_demand` on its non-PCI HVM target (`X43-0047-03`), and `XENMEM_reserved_device_memory_map` is reachable by all unprivileged qubes (`X43-0047-02`).
- `check_get_page_from_gfn()` (`1921-1965`) is `clean`; its `-EPERM` return for `p2m_mmio_direct` hits debug-only `ASSERT_UNREACHABLE()` in external callers `get_paged_frame()` (`grant_table.c:515`) and `hvmemul_acquire_page()` (`emulate.c:483`), which compile out cleanly to error fallbacks in Qubes release builds (`# CONFIG_DEBUG is not set`) and are already tracked (`11327-09` / `X44-0096-04` / `X44-0031-03`).

## Model Record

- Session model (verified from transcript `/root/.omo/agent/sessions/--srv-lanes-XF43-0047--/2026-12-21T05-39-04-970Z_01a2971c-508a-7b3a-af84-2e019c550658.jsonl` and `lane.conf`):
  - Source audit, ledger, checklist, variant/duplicate search, and findings: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns, no refusal fallbacks).
  - Source review only: no fix code, no patches, no lab tests, no public posts, and no judge queue items created.
