# Summary — XF44-0092 (Chunk `X44-0092`, tree `r44`)

- **Chunk**: `X44-0092` | tree `r44` | class `G` | `xen/arch/x86/hvm/grant_table.c:1-75` (75 lines, 2 functions)
- **Model used**: `ai-gateway/gemini/gemini-4-neon` (xhigh) for all steps (source audit, bug-class pass, upstream/r43/tracker duplicate check, variant analysis, and report writing); no refusal fallback occurred.

## Function Counts
- Total functions: `2`
- `clean`: `0`
- `lead`: `2`
- `unreachable`: `0`
- `not-built`: `0`

## Leads by Confidence
1. **`X44-0092-02` (`xen/arch/x86/hvm/grant_table.c:49`, `replace_grant_p2m_mapping`)** — `defect: high`, `trigger under Qubes defaults: high` (on `r44` only; already fixed in `r43` via `0510-xsa543.patch` / QSB-126).
   - **Duplicate status**: Known upstream vulnerability **XSA-543 / CVE-2026-142564** (3 Dec 2026), already fixed in supported Qubes R4.3 (`xen-4.19.6-7+`) and already recorded as an R4.4 devel packaging gap in `/srv/qubes-lab/tracker/proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/README.md` (R4.4 `main` takes XSAs via upstream point releases per `QubesOS/qubes-vmm-xen#229`). Still unpatched in `r44` (`qubes-vmm-xen main`, `4.22.0-1`, `9b0525df4bcc`) and `QubesOS/xen dev-qubes`.
2. **`X44-0092-01` (`xen/arch/x86/hvm/grant_table.c:29`, `create_grant_p2m_mapping`)** — `defect: high`, `trigger under Qubes defaults: low`.
   - **New finding** (not in tracker, not fixed in `r43`, `r44`, or `QubesOS/xen dev-qubes`): `create_grant_p2m_mapping()` returns `GNTST_general_error` whenever `p2m_add_page()` returns non-zero without checking or rolling back an already-written host P2M entry. `ept_set_entry()` and `p2m_pt_set_entry()` can return non-zero after installing the host P2M entry (via `p2m_altp2m_propagate_change()` `-ENOMEM` without `domain_crash`, or post-write `iommu_legacy_map()`/`iommu_iotlb_flush()` error with async `vcpu_pause_nosync`). Caller `map_grant_ref()` skips `replace_grant_host_mapping()` and releases `put_page_type`, `put_page`, and `act->pin`, leaving an uncounted P2M (and potentially IOMMU) grant mapping. Under Qubes defaults (`altp2m=0`), only the post-write IOMMU error sub-paths in driver domains apply.

## `scope.tsv` Reachability Note Check
- `scope.tsv` class `G` is accurate.
- Precision correction on the reachability note ("grant table hypercalls, mapping and copy paths, used by every qube and by its backends"): `xen/arch/x86/hvm/grant_table.c` is reached only by domains with `paging_mode_external(current->domain)` (HVM and PVH qubes, including HVM driver domains `sys-net` and `sys-usb`), and only via grant map/unmap hypercalls (`GNTTABOP_map_grant_ref`, `GNTTABOP_unmap_grant_ref`, `GNTTABOP_unmap_and_replace`). It is **not** reached by `GNTTABOP_copy` or by PV64 domains (PV64 stubdomains and PV64 dom0 use `xen/arch/x86/pv/grant_table.c`).
