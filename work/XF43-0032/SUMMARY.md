# Summary — XF43-0032 (Chunk `X43-0032`, tree `r43`)

- **Chunk:** `X43-0032` | tree `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9) | class `G` (`G04 grant tables`) | `xen/arch/x86/hvm/grant_table.c:1-76` (76 lines, 2 functions)
- **Qubes patches touching chunk:** `0510-xsa543.patch` (lines 41, 42, 50 in `replace_grant_p2m_mapping`)

## Counts

| Metric | Count |
|---|---:|
| Functions | 2 |
| Clean | 1 (`replace_grant_p2m_mapping`) |
| Lead | 1 (`create_grant_p2m_mapping`) |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by confidence

1. **`X43-0032-01`** (`xen/arch/x86/hvm/grant_table.c:29`, `create_grant_p2m_mapping`) — `defect: high`, `trigger under Qubes defaults: low`.
   - `create_grant_p2m_mapping()` returns `GNTST_general_error` on any non-zero `p2m_add_page()` return without rolling back a newly written host P2M entry; `ept_set_entry()` (`altp2m` propagation `-ENOMEM` without `domain_crash`, or VT-d failure) and `p2m_pt_set_entry()` (AMD IOMMU sync failure with async `domain_crash`) can fail after installing `p2m_grant_map_rw/ro`, causing `map_grant_ref():undo_out` to drop page/type references and grant pin while the P2M mapping stays live.
   - **Duplicate note:** matches `X44-0092-01` (`r44`, `/srv/qubes-lab/tracker/work/XF44-0092/FINDINGS.md`), verified as `code-note` in `/srv/qubes-lab/tracker/work/XV-010/VERIFY.md` (real error-path defect; `altp2m` is off under Qubes defaults and IOMMU errors crash the mapping domain).
   - **r43 vs r44 delta:** `replace_grant_p2m_mapping()` in `r43` already includes `0510-xsa543.patch` (XSA-543 / CVE-2026-142564), closing the RO/RW grant-type mismatch (`X44-0092-02` in `r44`) and verifying cleanly in `r43`.

## `scope.tsv` reachability check

- Class `G` is accurate: HVM and PVH qubes and HVM driver domains (`sys-net`, `sys-usb`) reach both functions via `GNTTABOP_map_grant_ref`, `GNTTABOP_unmap_grant_ref`, and `GNTTABOP_unmap_and_replace`.
- Two narrow inaccuracies in `scope.tsv`'s note ("grant table hypercalls, mapping and copy paths, used by every qube and by its backends"):
  1. PV64 stub domains (`paging_mode_external(d) == false`) do not reach `xen/arch/x86/hvm/grant_table.c`; `asm/grant_table.h:21-23,30-32` route them to `xen/arch/x86/pv/grant_table.c`.
  2. `GNTTABOP_copy` does not call either function in this file; only map, unmap, and unmap-and-replace reach it.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0032 LEDGER.tsv`: `OK X43-0032 rows=2`
- `LEDGER.times`: 2 rows logged sequentially in source order (`create_grant_p2m_mapping` at `2026-12-21T05:35:49Z`, `replace_grant_p2m_mapping` at `2026-12-21T05:39:40Z`).
- Source review only: no lab tests, no exploit/PoC code, no patches written, nothing queued or posted.

## Models used (from session transcript)

- Source review, caller/callee tracing, bug-class checklist, variant/duplicate search, and report writing (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns in session transcript; zero refusal fallbacks).
- Local semantic similarity and query index (`xenidx.py`): `Qwen/Qwen3-Embedding-0.6B` (local CPU embeddings).
