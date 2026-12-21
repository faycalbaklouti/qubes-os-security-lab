# Summary — Lane XF44-0133 (Chunk `X44-0133`, `xen/common/memory.c:1401-2164`, tree `r44`)

## Function Counts (`LEDGER.tsv`)

| Metric | Count | Functions |
|---|---:|---|
| Total functions in chunk | 7 | `acquire_resource`, `do_memory_op`, `clear_domain_page`, `copy_domain_page`, `destroy_ring_for_helper`, `check_get_page_from_gfn`, `prepare_ring_for_helper` |
| `clean` | 5 | `acquire_resource` (`1402-1548`), `clear_domain_page` (`2037-2043`), `copy_domain_page` (`2045-2053`), `destroy_ring_for_helper` (`2055-2066`), `prepare_ring_for_helper` (`2124-2154`) |
| `lead` | 2 | `do_memory_op` (`1550-2035`), `check_get_page_from_gfn` (`2078-2122`) |
| `unreachable` | 0 | — |
| `not-built` | 0 | — |

Ledger gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0133 LEDGER.tsv` -> `OK X44-0133 rows=7`.

## Leads by Confidence (`FINDINGS.md`)

| Lead ID | Location | Defect Rating | Trigger Under Qubes Defaults | Upstream / Tracker Duplicate Status | Summary |
|---|---|---|---|---|---|
| `X44-0133-01` | `xen/common/memory.c:1995` (`do_memory_op`, `XENMEM_reserved_device_memory_map`) | `high` | `high` | **New lead** (`EXP-U19/covered-clean.md:73` dismissed the Intel RMRR info leak without checking `xhci-dbc.c:1443`, `amd_iommu_get_reserved_device_memory()`'s unpreempted 65,536-BDF `pcidevs_lock()` loop, or the compat `!nr` probe entry count bug; unfixed in `r44`, `r43`, and Xen `4.23-unstable` `119f9b8f47`) | Toolstack-only `XENMEM_reserved_device_memory_map` (`#if defined(__XEN__) \|\| defined(__XEN_TOOLS__)`) lacks any XSM or privilege check in both `do_memory_op()` and `compat_memory_op()`, exposing host RMRR/IVMD/DbC machine PFN ranges and PCI SBDF probing to every qube and allowing any unprivileged qube on AMD-Vi hosts to trigger an unpreempted `ivrs_bdf_entries` (up to 65,536) loop acquiring and releasing the global `pcidevs_lock()`. |
| `X44-0133-02` | `xen/common/memory.c:1588` (`do_memory_op`, `XENMEM_populate_physmap`) | `high` | `medium` | Known audit finding: duplicate of `EXP-U4-04` (`proofs/xenproject__xen__pod-order-and-chunk/README.md`, mailed to `xen-devel` `2026-12/msg00937.html`; still unfixed in `r44`, `r43`, and Xen `4.23-unstable` `119f9b8f47`) | `do_memory_op()` permits `XENMEMF_populate_on_demand` under `XSM_TARGET` (which allows a PV64 stub domain targeting its HVM qube), bypassing XSA-158's `max_order(curr_d)` (`9`) cap up to `MAX_ORDER` (`18` on x86_64, 262,144 pages) and running up to 262,144 unpreempted 4 KiB `mark_populate_on_demand()` iterations per extent when given an odd GFN on any non-passthrough HVM qube. |
| `X44-0133-03` | `xen/common/memory.c:2112` (`check_get_page_from_gfn`) | `high` | `low` | Known audit finding: duplicate of `11327-09` / `XKe2e2-xen-03-gnttab-eperm` (`verification/xen-recheck-2026-12-12/11327-09-gnttab-eperm.md`, `proofs/xen__staging-rfc-e2e-2026-12-12/README.md:21`; still unfixed in `r44`, `r43`, and Xen `4.23-unstable` `119f9b8f47`) | XSA-378 (`753cb68e6530`) added `return -EPERM;` for `p2m_mmio_direct` in `check_get_page_from_gfn()`, violating the `{0, -EAGAIN, -EINVAL}` switch contract in `get_paged_frame()` (`grant_table.c:515`) and `hvmemul_acquire_page()` (`hvm/emulate.c:506`) and hitting `ASSERT_UNREACHABLE()` on debug builds (`CONFIG_DEBUG=y`); safe fallthrough to `-EINVAL` on Qubes release builds (`# CONFIG_DEBUG is not set`). |

No JUDGE-QUEUE items or `proof-for-publish/` folders were queued by this source-review finder lane (`X44-0133-02` and `X44-0133-03` are already covered by existing audit submissions, and `X44-0133-01` goes to the wave's independent verifier and lab lane per wave rules).

## Discrepancies in `scope.tsv` Reachability Note

1. `scope.tsv` states `"XENMEM_access_op only from the stub domain on its target"`, but `CONFIG_VM_EVENT` is unset in Qubes `xen/.config`, so `mem_access_memop()` (`xen/include/xen/mem_access.h:101-106`) compiles to an inline `-ENOSYS` stub for every caller including stub domains.
2. `scope.tsv` states `"altp2m, PoD and nested p2m are off unless configured"`, but `XENMEM_populate_physmap` with `XENMEMF_populate_on_demand` (`xen/common/memory.c:1588-1596`) is reachable by any PV64 stub domain on a non-passthrough HVM target qube without prior toolstack PoD configuration.
3. `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:1995-2020`, `compat/memory.c:382-407`) is reachable by every qube due to the missing XSM/privilege check (`LEAD X44-0133-01`).

## Models Used (from session transcripts)

- **Function-by-function source review & `LEDGER.tsv` / `LEDGER.times` (`attempt-1/out.jsonl`):** `ai-gateway/gemini/gemini-4-neon` (primary configured lane model, `xhigh`) with retry-engine fallback turns on `ai-gateway/gemini/gemini-4-carbon`.
- **Callee/caller/XSA/duplicate/variant verification, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `ledger_check.py` validation (`out.jsonl`):** `ai-gateway/gemini/gemini-4-neon` (`xhigh`) and `ai-gateway/gemini/gemini-4-carbon` (retry-engine fallback).
