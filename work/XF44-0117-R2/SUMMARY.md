# Summary — XF44-0117-R2 (Chunk X44-0117, Fresh Review R2)

- **Chunk:** `X44-0117` (`trees/r44`, class `G`, 1,322 lines across `xen/arch/x86/mm/hap/{guest_walk.c,guest_walk_2.c,guest_walk_3.c,guest_walk_4.c,hap.c,nested_ept.c}`)
- **Gate check:** `ledger_check.py X44-0117 LEDGER.tsv` -> `OK X44-0117 rows=43` (`LEDGER.times` has 43 incremental UTC timestamps in source order).

## Function Verdict Counts
- **Total functions:** `43`
- **lead:** `3` (`hap_p2m_ga_to_gfn`, `hap_track_dirty_vram`, `hap_update_paging_modes`), producing `8` distinct leads in `FINDINGS.md`
- **clean:** `20`
- **unreachable:** `20` (9 dom0/boot-only HAP domctl/init functions + `hap_p2m_ga_to_gfn_real_mode` + all 10 `nested_ept.c` functions behind `nestedhvm=0` under Qubes defaults)
- **not-built:** `0`

## Leads by Confidence / Ratings

1. **`LEAD X44-0117R2-01`** (`xen/arch/x86/mm/hap/hap.c:783`, `hap_update_paging_modes`) — **`defect: high` / `trigger under Qubes defaults: high`**
   - Pre-populates 64-bit `guest_cr[3] >> PAGE_SHIFT` before acquiring `paging_lock(d)` (level 64), whereas `vmx_load_pdptrs()` under `paging_lock(d)` truncates `guest_cr[3]` to `uint32_t` and calls `get_page_from_gfn(..., P2M_ALLOC)`. When PoD is active (enabled by default in Qubes for HVM qubes without PCI passthrough when `maxmem > memory`, and PVH qubes without `memory-hotplug`) and the low 32-bit GFN is a PoD entry, `p2m_pod_demand_populate()` acquires `pod_lock(p2m)` (level 48), hitting the unconditional release-build `_check_lock_level()` `BUG()` host panic (`64 > 48`). Present in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`); also tracked from `vmx.c` as `X44-0059-01`.

2. **`LEAD X44-0117R2-02`** (`xen/arch/x86/mm/hap/guest_walk.c:78`, `hap_p2m_ga_to_gfn`) — **`defect: high` / `trigger under Qubes defaults: high`**
   - In 3-level PAE mode (`GUEST_PAGING_LEVELS == 3`), advances `top_map` by `cr3 & ~(PAGE_MASK | 31)` (up to `0xfe0` = 4,064 bytes) and passes unmasked 64-bit `ga` to `guest_walk_tables_3_levels()`, where `guest_l3_table_offset(va)` expands to `l3_table_offset(va)` = `(va >> 30) & 511` (`guest_pt.h:174`). Any 32-bit PAE HVM/PVH guest triggering a walk with `ga >= 4 GiB` (e.g. via hypercall handle wrap-around where `guest_handle_okay()` is unconditionally `true` for external paging, or multi-page string emulation at `emulate.c:910`) reads up to 4,064 bytes out-of-bounds past `top_mfn` into adjacent physical host page `top_mfn + 1` (information-leak oracle over adjacent RAM or host `#PF` panic on an unmapped directmap hole). Present in `r43`, `r44`, and upstream `HEAD`.

3. **`LEAD X44-0117R2-03`** (`xen/arch/x86/mm/hap/guest_walk.c:67`, `hap_p2m_ga_to_gfn`) — **`defect: medium` / `trigger under Qubes defaults: medium`**
   - `!top_page` error path clears only `PFEC_page_present` (and conditionally `PFEC_insn_fetch`), leaving synthetic `PFEC_implicit` (`1U << 18 = 0x40000`) in `*pfec` (incomplete XSA-173 sanitization). Via `hvmemul_linear_to_phys()` (`emulate.c:896-902,911-927`), `0x40000` reaches `__vmx_inject_exception()` (`vmx.c:2012-2013`), causing a host `ASSERT` panic on debug builds, VM-entry control failure `VMX_INSN_INVALID_CONTROL_STATE` + VMCS dump + `domain_crash()` on Qubes release builds, or non-architectural `#PF` error code injection on AMD SVM. Present in `r43`, `r44`, and upstream `HEAD`.

4. **`LEAD X44-0117R2-06`** (`xen/arch/x86/mm/hap/hap.c:72`, `hap_track_dirty_vram`) — **`defect: medium` / `trigger under Qubes defaults: medium`**
   - After an unlocked `d->is_dying` check in `dm.c:54` and `vzalloc()` at `hap.c:68`, acquires `paging_lock(d)` without re-checking `d->is_dying`. Racing a 1-vCPU Qubes PV64 stubdom `XEN_DMOP_track_dirty_vram` call against dom0 `hap_teardown()` allocates a fresh `d->arch.hvm.dirty_vram.hap` after `hap_teardown()` freed it and drained `total_pages` to 0, permanently leaking that xenheap allocation because `hap_final_teardown()` does not free it and `paging_final_teardown()` skips `hap_teardown()`. Present in `r43`, `r44`, and upstream `HEAD`.

5. **`LEAD X44-0117R2-04`** (`xen/arch/x86/mm/hap/guest_walk.c:49`, `hap_p2m_ga_to_gfn`) — **`defect: medium` / `trigger under Qubes defaults: low`**
   - Maps `top_page` writable without checking `p2m_is_discard_write(p2mt)` (`p2m_ram_ro`) or `p2mt == p2m_ioreq_server`, allowing `guest_walk_tables()` -> `set_ad_bits()` (`cmpxchg`) to set bit 5 (`_PAGE_ACCESSED`) and bit 6 (`_PAGE_DIRTY`) inside read-only or ioreq-server write-protected guest pages (same variant in `map_domain_gfn()` at `mm/guest_walk.c:548`). Does not affect `p2m_grant_map_ro`. Present in `r43`, `r44`, and upstream `HEAD`.

6. **`LEAD X44-0117R2-05`** (`xen/arch/x86/mm/hap/guest_walk.c:49`, `hap_p2m_ga_to_gfn`) — **`defect: high` / `trigger under Qubes defaults: low`**
   - Calls `p2m_get_page_from_gfn(p2m, ..., P2M_ALLOC | P2M_UNSHARE)` with `p2m = nestedp2m` (from `paging_gva_to_gfn` at `p2m.c:1655-1657`). In `p2m_get_page_from_gfn()`'s slow path (`p2m.c:414-416`), `get_gfn_type_access(p2m, ...)` write-locks `nestedp2m` while `put_gfn(p2m->domain, ...)` unlocks `hostp2m`, leaving `nestedp2m` permanently locked and corrupting `hostp2m` lock state. Requires `nestedhvm=1` (disabled under Qubes defaults). Present in `r43`, `r44`, and upstream `HEAD`.

7. **`LEAD X44-0117R2-07`** (`xen/arch/x86/mm/hap/hap.c:96`, `hap_track_dirty_vram`) — **`defect: medium` / `trigger under Qubes defaults: low`**
   - Drops `paging_lock(d)` before `p2m_change_type_range()`, allowing concurrent `XEN_DMOP_track_dirty_vram` calls to reorder range removal/addition and leak unbounded `struct range` Xen heap allocations into `p2m->logdirty_ranges` (no `rangeset_limit`), and omits a `begin_pfn + nr_frames` wrap-around check. Mitigated under Qubes defaults because `libxl_dm.c:2085` hardcodes stubdoms to 1 vCPU. Present in `r43`, `r44`, and upstream `HEAD`.

8. **`LEAD X44-0117R2-08`** (`xen/arch/x86/mm/hap/hap.c:127`, `hap_track_dirty_vram`) — **`defect: low` / `trigger under Qubes defaults: medium`**
   - Invokes non-preemptible `p2m_log_dirty_range()` (`p2m.c:2192-2218`) under `domain_pause(d)` and `p2m_lock(p2m)` for up to 262,144 (`GB(1) >> PAGE_SHIFT`, `dm.c:51`) GFNs calling `p2m_change_type_one()` per frame (plus unpreempted `p2m_change_type_range()` at `hap.c:103,110,156`), creating a pCPU latency / soft-lockup risk from a 1-vCPU Qubes stubdom. Present in `r43`, `r44`, and upstream `HEAD`.

## Corrections to `scope.tsv` Reachability Note
- `scope.tsv` states `altp2m, PoD and nested p2m are off unless configured`. Against Qubes OS defaults (`qubes-core-admin/qubes/vm/qubesvm.py:2488-2489`, `templates/libvirt/xen.xml:10-19`, `tools/libs/guest/xg_dom_x86.c:1369-1370`), **PoD is ON by default** for HVM qubes without PCI passthrough when `maxmem > memory` (default `4000 MiB > 400 MiB`) and for PVH qubes without `memory-hotplug`.
- `xen/arch/x86/mm/hap/nested_ept.c` is unreachable under Qubes defaults (`templates/libvirt/xen.xml:25-27` disables `vmx` and `svm`).

## Model Record (from session transcript)
- **Source review, incremental function ledger, bug-class pass, duplicate checks, r43 comparison, variant analysis, and report writing:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in `/root/.omo/agent/sessions/--srv-lanes-XF44-0117-R2--/2026-12-21T10-15-17-066Z_01a29819-2f4a-7aa6-b4b0-a7fb357f8309.jsonl`, no refusal fallbacks). No code patches or public prose were written or queued (source review finder lane only).
