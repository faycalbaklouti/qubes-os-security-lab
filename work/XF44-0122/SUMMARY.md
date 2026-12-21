# Summary: XF44-0122 (`X44-0122`, `xen/arch/x86/mm/p2m-pod.c:1-1445`, tree `r44`)

## Counts

| Metric | Count |
|---|---:|
| Total functions in chunk | 24 |
| `clean` | 11 |
| `lead` | 7 |
| `unreachable` | 6 |
| `not-built` | 0 |
| Distinct leads in `FINDINGS.md` | 7 |

Note: the 7 function rows marked `lead` in `LEDGER.tsv` are `p2m_pod_set_cache_target`, `p2m_pod_set_mem_target`, `decrease_reservation`, `p2m_pod_zero_check_superpage` (covers `X44-0122-01` and `X44-0122-07`), `p2m_pod_zero_check`, and `mark_populate_on_demand` + `guest_physmap_mark_populate_on_demand` (paired caller/callee in `X44-0122-06`).

## Scope Verification vs `scope.tsv`

`scope.tsv` notes that PoD is off unless configured. Checking `qubes-core-admin` (`qubes/vm/qubesvm.py:2488`, `templates/libvirt/xen.xml:10-19`, `qubes/qmemman/systemstate.py:250`) and Xen toolstack code (`tools/libs/light/libxl_dom.c:597-598,1121-1122`, `tools/libs/guest/xg_dom_x86.c:1369-1370,1463`, `tools/python/xen/lowlevel/xc/xc.c:1381`) shows that PoD **is active under Qubes OS defaults**:
1. For all HVM qubes without PCI passthrough (and any PVH qube whose kernel/template does not advertise `memory-hotplug`), `vm.use_memory_hotplug` is `False`, so `xen.xml` emits `<memory>{{ vm.maxmem }}</memory>` and `<currentMemory>{{ vm.memory }}</currentMemory>`. When `maxmem > memory` (default `memory=400`, `maxmem=4000`), `xg_dom_x86.c` populates the domain with `XENMEMF_populate_on_demand` and sets the PoD cache target via `xc_domain_set_pod_target`.
2. Dom0 `qmemman` reacts to guest writes to `/local/domain/<domid>/memory/meminfo` by calling `xc.domain_set_target_mem()` -> `xc_domain_set_pod_target()` -> `XENMEM_set_pod_target`.
3. Even when an HVM qube starts with `maxmem == 0` (no boot-time PoD), its PV64 stub domain can activate PoD at runtime via `XENMEM_populate_physmap` with `XENMEMF_populate_on_demand` (`X44-0122-06`).

## Leads by Confidence

| Lead ID | Location | Defect | Trigger (Qubes defaults) | Duplicate / Upstream Status | One-line Summary |
|---|---|---|---|---|---|
| `X44-0122-01` | `xen/arch/x86/mm/p2m-pod.c:773` | `high` | `high` | Tracked in `patches/verified/xen-qemu/11327-08-*.patch`; fixed post-4.22.0 in `stable-4.22` `7c0d759cd9` (unfixed in `r44`, `r43`, and `repos/xen` `dev-qubes`) | `p2m_is_ram()` in PoD zero-check accepts `p2m_ioreq_server` and `p2m_ram_ro`, hitting `BUG_ON` host panic at `asm/p2m.h:1050` on `out_reset` and leaking `ioreq.entry_count` |
| `X44-0122-04` | `xen/arch/x86/mm/p2m-pod.c:681` | `high` | `high` | Novel (unfixed in `r44`, `r43`, upstream `repos/xen`, and tracker) | Non-preemptible `p2m_pod_set_cache_target(..., 0)` under `gfn_lock` and `pod_lock` drains arbitrary `pod.count` when guest lowers `pod.entry_count` via `add_to_physmap`/`exchange`/grant-map |
| `X44-0122-06` | `xen/arch/x86/mm/p2m-pod.c:1399` | `high` | `high` | Duplicate of `proofs/xenproject__xen__pod-order-and-chunk/` (`EXP-U4-04`, mailed via `JQ-MAIL-1513`; unfixed in `r44`, `r43`, and `repos/xen`) | PV64 stubdom reaches `mark_populate_on_demand` on live non-PCI HVM targets without control-domain/`creation_finished`/`is_dying` checks and runs up to 262,144 non-preemptible iterations per extent |
| `X44-0122-02` | `xen/arch/x86/mm/p2m-pod.c:256` | `high` | `medium` | Novel (unfixed in `r44`, `r43`, upstream `repos/xen`, and tracker) | `hypercall_preempt_check()` inside the 2 MiB superpage freeing loop of `p2m_pod_set_cache_target()` permanently leaks up to 511 pages on `d->page_list` per `-ERESTART` |
| `X44-0122-03` | `xen/arch/x86/mm/p2m-pod.c:315` | `medium` | `medium` | Novel (unfixed in `r44`, `r43`, upstream `repos/xen`, and tracker) | Unlocked double read of `domain_tot_pages(d)` and `pod.entry_count` clamp in `p2m_pod_set_mem_target()` violate `ASSERT(pod_target >= p2m->pod.count)` and enter the preemptible shrinking loop (`X44-0122-02`) |
| `X44-0122-05` | `xen/arch/x86/mm/p2m-pod.c:915` | `high` | `low` | Fixed post-4.22.0 in `repos/xen` `41ddcfe808` (`stable-4.22` `47b8f2047c`); unfixed in `r44` and `r43`; noted in tracker `rdevel-4.22.0-xsa-gap` | `p2m_pod_zero_check()` holds up to 16 `map_domain_page()` slots across `p2m_set_entry()`, exhausting 1-vCPU PV stubdom mapcache on debug builds or > 5 TiB / `mem_hotplug` hosts |
| `X44-0122-07` | `xen/arch/x86/mm/p2m-pod.c:734` | `medium` | `low` | Novel (unfixed in `r44`, `r43`, upstream `repos/xen`, and tracker) | Latent `!superpage_aligned(gfn)` `goto out` before `gfn_lock()` executes unbalanced `gfn_unlock()` (masked by 2 MiB alignment at both current call sites) |

## Model Record (from session transcripts)

- Sequential function reading and `LEDGER.tsv` / `LEDGER.times` creation (`attempt-1`): `ai-gateway/gemini/gemini-4-neon` (198 assistant turns) and fallback `ai-gateway/gemini/gemini-4-carbon` (30 assistant turns).
- Full 1,445-line independent re-verification, caller/XSM/Qubes-default tracing, `xenidx.py` similarity & pattern queries, duplicate search, `CHECKLIST.md`, and `FINDINGS.md` (current session): `ai-gateway/gemini/gemini-4-neon` (23 assistant turns).
- `ledger_check.py` gate verification, `SUMMARY.md`, remote sync to `aws`, and `STATUS` (current session post-fallback): `ai-gateway/gemini/gemini-4-carbon`.
- Per workspace rules for Gemini sessions, only internal source-review deliverables were written; no submitted patches, user-facing prose, or `JUDGE-QUEUE` items were created.
