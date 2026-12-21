# Summary — XF44-0097 (`X44-0097`, `xen/common/grant_table.c:1408-2590`, tree `r44`)

## Counts
- Functions reviewed: **15** (`ledger_check.py`: `OK X44-0097 rows=15`)
- `clean`: **11**
- `lead`: **2** functions (`unmap_common`, `gnttab_unpopulate_status_frames`), yielding **3** distinct leads (`X44-0097-01`, `X44-0097-02`, `X44-0097-03`)
- `unreachable`: **2** (`gnttab_populate_status_frames`, `grant_table_init`)
- `not-built`: **0**

## Leads by confidence
1. **`X44-0097-02`** (`xen/common/grant_table.c:1880`, `gnttab_unpopulate_status_frames`) — **defect: high**, **trigger under Qubes defaults: low**.
   - Incomplete XSA-255 fix (`38bfcc165d`): for `paging_mode_translate(d)` (HVM/PVH), failure on status frame `i >= 1` after `page_set_owner(pg, NULL)` on frame `0` calls asynchronous `domain_crash(d)` and unlocks `grant_write_lock(gt)` with `gt_version == 2` intact, so a second vCPU already waiting on `grant_write_lock(gt)` in `gnttab_set_version()` re-enters and hits release-build `BUG_ON(page_get_owner(pg) != d)` (whole-host panic). Blocked under Qubes OS defaults by Patch 1015 (`GNTTAB_MAX_VERSION = 1`), but directly triggerable on hosts booted with `gnttab=max-ver:2` (and upstream Xen defaults). Still present in `r43` and newest upstream Xen (`119f9b8f47`).
2. **`X44-0097-01`** (`xen/common/grant_table.c:1469`, `unmap_common`) — **defect: high**, **trigger under Qubes defaults: unknown**.
   - Introduced by `a62776332c`: `op->ref = map->ref; ref = map->ref;` reads unlocked `map->ref` twice under `-fno-strict-aliasing` while concurrent vCPUs mutate `map->ref` (`MAPTRACK_TAIL` or remap). If two loads are emitted, `op->ref` can pass unchecked into `unmap_common_complete():1628` (`active_entry_acquire(rgt, op->ref)`), causing OOB active-table access or `act->pin` corruption/underflow. Entry point and `vcpus=2` are enabled by default in Qubes; actual triggerability in shipped binaries depends on whether GCC 14.3.1 emits two loads after inlining `unmap_common`. Still present in `r43` and newest upstream Xen (`119f9b8f47`).
3. **`X44-0097-03`** (`xen/common/grant_table.c:1450`, `unmap_common`) — **defect: medium**, **trigger under Qubes defaults: low**.
   - Early `domain_crash(ld); return;` on `rcu_lock_domain_by_id(dom) == NULL` leaves stack-allocated `common[i].status` uninitialized, copying 2 uninitialized Xen stack bytes to guest RAM in `gnttab_unmap_grant_ref()` / `gnttab_unmap_and_replace()`. Reachable only via an IOMEM grant held by a PV domain (e.g. PV64 stubdom) after the granter is destroyed, and `domain_crash(ld)` immediately crashes `ld`. Still present in `r43` and newest upstream Xen (`119f9b8f47`).

## Check of `scope.tsv` reachability note
`scope.tsv` describes `xen/common/grant_table.c` as: *"grant table hypercalls, mapping and copy paths, used by every qube and by its backends"*. Within lines `1408-2590`, three refinements apply under Qubes OS defaults:
- `grant_table_init` (`1987-2076`) is dom0/boot-only (`domain_create`), not guest-reachable.
- `gnttab_populate_status_frames` (`1811-1843`) and `gnttab_unpopulate_status_frames` (`1846-1914`) are grant-table-v2-only and unreachable under Qubes OS defaults because Patch 1015 sets `GNTTAB_MAX_VERSION = 1` (`opt_gnttab_max_version = 1`).
- `gnttab_transfer` (`2284-2524`), `gnttab_prepare_for_transfer` (`2221-2281`), and `gnttab_unmap_and_replace` (`1765-1808`) are rejected for HVM/PVH callers by `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:44-58`, plus `steal_page()` rejecting `paging_mode_external(d)` for transfer); under Qubes defaults only PV64 stub domains can invoke them directly (while HVM/PVH domains can still be receivers of `GNTTABOP_transfer`).

## Already-tracked note
- The PV IOMMU `err != 0` error path in `unmap_common()` (`1584-1595`) leaving `op->done` set was observed during the pass and confirmed as already tracked in `/srv/qubes-lab/tracker/work/EXP-U68-ver/SUMMARY.md` (`EXP-U68-H1`, non-security hardening).

## Model record (from session transcript)
- Setup and metadata inspection: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Sequential function-by-function review (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Bug-class audit (`CHECKLIST.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Lead analysis, upstream git/XSA duplicate check, `r43` comparison, and `xenidx.py` variant checks (`FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Refusal fallbacks: none (all assistant turns in the session transcript ran on `ai-gateway/gemini/gemini-4-neon`).
- Source review only: no lab runs, no patches/PRs/issues/mails queued, no `proof-for-publish/` artifacts.
