# Chunk X44-0208 Review Summary

- **Chunk:** `X44-0208` | tree `r44` (Xen 4.22.0 + Qubes patch queue) | class `G` (priority `G10`)
- **Files reviewed:** `xen/include/xen/sched.h:1-1344` (39 functions) and `xen/include/xen/seqcount.h:1-139` (7 functions), 1,483 lines total

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 46 |
| `clean` | 34 |
| `lead` | 1 |
| `unreachable` | 8 |
| `not-built` | 3 |

Ledger gate result: `OK X44-0208 rows=46` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0208 LEDGER.tsv`).

## Leads by Confidence

| Lead ID | Location | Defect | Trigger under Qubes defaults | Duplicate status | Summary |
|---|---|---|---|---|---|
| `X44-0208-01` | `xen/include/xen/sched.h:693` | `medium` | `low` | Novel (unfixed in `r44`, `r43`, upstream `QubesOS/xen`, and tracker; related but distinct from `X44-0122-03` double-read TOCTOU in `p2m_pod_set_mem_target`) | Unlocked callers of `domain_tot_pages(d)` (`XENMEM_current_reservation`, `getdomaininfo`, `p2m_pod_set_mem_target`, etc.) race `assign_pages()` updating `d->extra_pages` before `d->tot_pages` (`page_alloc.c:2611` vs `2648`), triggering `ASSERT(d->extra_pages <= d->tot_pages)` crash in debug builds and `unsigned int` underflow (`0xffffffff`) in release builds when `domain_tot_pages(d) == 0` |

## Reachability vs `scope.tsv`

- `xen/include/xen/sched.h` (`class G`, 512 compile-unit uses: BOOT 19, D0 90, G 403): Accurate at file level. 28 of the 39 inline functions are compiled and reachable by untrusted PVH/HVM qubes, PV64 stub domains, or driver domains under Qubes defaults. 8 compiled functions are strictly dom0-only or `__init` boot-only (`is_system_domain`, `domain_update_node_affinity`, `first_domain_in_cpupool`, `next_domain_in_cpupool`, `vcpu_cpu_dirty` [non-ASSERT caller is dom0 debug keyhandler only], `btcpupools_allocate_pools`, `btcpupools_dtb_parse`, `btcpupools_get_cpupool_id`), and 3 are not built on x86 release (`arch_init_idle_domain`, `is_pv_64bit_vcpu`, `btcpupools_get_domain_pool_id`).
- `xen/include/xen/seqcount.h` (`class G`, 7 compile-unit uses: G 7): Accurate. All 7 inline functions are inlined into `xen/common/sched/core.c` (`vcpu_runstate_change`, `vcpu_runstate_get`, `vcpu_runstate_get_running`) and are guest-reachable via `VCPUOP_get_runstate_info` and vCPU scheduling transitions.

## Model Record (from session transcript)

- **Source review, caller tracing, bug-class checklist, duplicate/variant checks, and report generation:** `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; 100% of assistant turns in session transcript; no refusal fallback triggered; no submitted patches or public prose written).
