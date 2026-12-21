# Bug-Class Checklist: X44-0122 (`xen/arch/x86/mm/p2m-pod.c:1-1445`, tree `r44`)

Scope correction vs `scope.tsv`: `scope.tsv` states PoD is off unless configured. Under Qubes OS defaults, `qubes-core-admin` (`qubes/vm/qubesvm.py:2488`, `templates/libvirt/xen.xml:10-19`) disables `use_memory_hotplug` for all HVM qubes (and PVH qubes without `memory-hotplug`), passing `<memory>=maxmem` > `<currentMemory>=memory` so `libxl`/`xg_dom_x86.c:1369-1370,1463` enables PoD at boot, and `qmemman` (`systemstate.py:250` -> `xc.c:1381`) calls `XENMEM_set_pod_target` on memory rebalances. Separately, a compromised PV64 stubdom can activate PoD at runtime on any non-passthrough HVM qube via `XENMEM_populate_physmap(XENMEMF_populate_on_demand)`.

## a. Sizes, counts, and indices from a guest
- Checked `order`, `gfn`, `left`, `chunk_order`, `pod_target`, `populated`, `entry_count`, and `count` across `p2m_pod_cache_add`, `p2m_pod_cache_get`, `p2m_pod_set_cache_target`, `p2m_pod_set_mem_target`, `decrease_reservation`, `p2m_pod_decrease_reservation`, `p2m_pod_demand_populate`, `mark_populate_on_demand`, and `guest_physmap_mark_populate_on_demand`.
- Checked `mrp->idx` modulo `ARRAY_SIZE(mrp->list)` (`pod_eager_reclaim:1119`, `pod_eager_record:1154`) and `POD_LAST_SUPERPAGE` (bit 63, `asm/p2m.h:335`).
- Checked `ffsl(gfn | left) - 1` in `p2m_pod_decrease_reservation:694` (bounded by `max_order(curr_d)=9`) and `guest_physmap_mark_populate_on_demand:1399` (unbounded up to `MAX_ORDER=18` via `memory.c:242`).
- Checked `pod_target = target - populated` (`p2m_pod_set_mem_target:330`) underflow/mismatch from unlocked double read of `domain_tot_pages(d)` (`315`, `327`).
- Leads: `X44-0122-03`, `X44-0122-06`.

## b. Guest-controlled array indices without nospec
- Checked all array accesses in `p2m-pod.c`: `mfns[i]`, `types[i]`, `map[i]` (`p2m_pod_zero_check`, bounded by `count <= POD_SWEEP_STRIDE`), `gfns[j]` (`p2m_pod_emergency_sweep`, bounded by `POD_SWEEP_STRIDE`), and `mrp->list[idx]` (`pod_eager_reclaim`/`pod_eager_record`, modulo 32). None use a guest-supplied index directly.
- Leads: none.

## c. Guest memory double-fetch and guest handle copies
- Checked all guest memory reads/writes: `p2m-pod.c` takes no guest handles directly; `p2m_pod_zero_check_superpage` and `p2m_pod_zero_check` read guest RAM contents via `map_domain_page()` for a quick check before unmapping and a full check after `p2m_tlb_flush_sync()`, which avoids TOCTOU against guest writes.
- Checked `domain_tot_pages(d)` double read without `page_alloc_lock` in `p2m_pod_set_mem_target:315,327`.
- Leads: `X44-0122-03`.

## d. Locking, lock order, RCU, teardown races, UAF
- Checked lock ordering (`gfn_lock`/`p2m_lock` -> `pod_lock` -> `lock_page_alloc`) across all 24 functions and `pod_unlock_and_flush`.
- Checked `d->is_dying` gating against `p2m_pod_empty_cache` (`rspin_barrier` at line 377): checked in `p2m_pod_set_mem_target:320`, `decrease_reservation:528`, `p2m_pod_demand_populate:1181`; absent in `mark_populate_on_demand` (touches `entry_count`/p2m only, not cache lists) and `p2m_pod_offline_or_broken_hit` (dom0/MCE only).
- Checked `p2m_pod_zero_check_superpage:734-735` jumping to `out: gfn_unlock()` (line 892) before `gfn_lock()` (line 745).
- Leads: `X44-0122-06`, `X44-0122-07`.

## e. Reference counts and page/mapcache leaks
- Checked `get_page`, `put_page_alloc_ref`, `put_page`, `page_list_del`/`page_list_add_tail` across `p2m_pod_cache_add`, `p2m_pod_cache_get`, `p2m_pod_set_cache_target`, `p2m_pod_empty_cache`, `p2m_pod_offline_or_broken_hit`, `p2m_pod_offline_or_broken_replace`, `decrease_reservation`, `p2m_pod_zero_check_superpage`, and `p2m_pod_zero_check`.
- Checked `p2m_pod_set_cache_target:256-261` leaking up to 511 pages on `d->page_list` when preempted mid-superpage.
- Checked `p2m_pod_zero_check:915-998` holding up to 16 `map_domain_page()` slots concurrently across `p2m_set_entry()`.
- Checked `p2m_pod_zero_check_superpage:813` leaking 512 `p2m->ioreq.entry_count` references when replacing an L1 table with a 2M PoD entry.
- Leads: `X44-0122-01`, `X44-0122-02`, `X44-0122-05`.

## f. Error paths leaving state half-updated
- Checked `p2m_set_entry` failure paths in `decrease_reservation:562,621,653`, `p2m_pod_zero_check_superpage:813,884`, `p2m_pod_zero_check:953,970,1010`, `p2m_pod_demand_populate:1238,1298`, and `mark_populate_on_demand:1363,1376`.
- Checked `p2m_pod_set_cache_target:246-262` leaving remaining pages of a popped 2M superpage on `d->page_list` on `-ERESTART` or `-EINVAL`.
- Checked `p2m_pod_zero_check_superpage:884` (`out_reset`) attempting to restore `p2m_ioreq_server` at `PAGE_ORDER_2M`.
- Leads: `X44-0122-01`, `X44-0122-02`.

## g. Hypercall continuations and preemption
- Checked all loops and `hypercall_preempt_check()` sites: `p2m_pod_set_cache_target:213,256`, `p2m_pod_empty_cache:391,402`, `p2m_pod_emergency_sweep:1094`.
- Checked non-preemptible paths: `decrease_reservation:681` calling `p2m_pod_set_cache_target(..., 0)` under `gfn_lock`+`pod_lock`; `guest_physmap_mark_populate_on_demand:1408-1413` running up to 262,144 `mark_populate_on_demand` calls without preemption; `mark_populate_on_demand:1333-1352` scanning up to 262,144 pre-shattered entries under `gfn_lock`; `pod_eager_reclaim:1132-1133` running up to 32*512 single-page checks under `gfn_lock`+`pod_lock` (bounded per fault by 32 MRP entries).
- Leads: `X44-0122-02`, `X44-0122-04`, `X44-0122-06`.

## h. ASSERT()-only checks and guest-reachable BUG()/BUG_ON()/domain_crash()
- Checked every `ASSERT()`, `BUG()`, `BUG_ON()`, and `domain_crash()` in `p2m-pod.c` and callees.
- Checked `p2m_pod_set_mem_target:339` `ASSERT(pod_target >= p2m->pod.count)` violated by `entry_count < count` clamp or `domain_tot_pages` TOCTOU (debug crash; silently enters shrinking path in release).
- Checked `p2m_pod_zero_check_superpage:884` reaching `BUG_ON(level > 1 && nt == p2m_ioreq_server)` at `asm/p2m.h:1050` (release host panic).
- Checked `p2m_pod_zero_check:935` reaching `BUG_ON(idx >= dcache->entries)` at `domain_page.c:147` (debug builds or >5 TiB hosts).
- Checked `#ifndef NDEBUG` owner/alignment checks in `p2m_pod_cache_add:54-74` (safe for non-special RAM under Qubes config where `CONFIG_MEM_SHARING` and `CONFIG_MEM_PAGING` are off).
- Leads: `X44-0122-01`, `X44-0122-03`, `X44-0122-05`.

## i. Uninitialised data copied to guest
- Checked `p2m_pod_get_mem_target:361-363` (dom0-only; `target` copied in `arch/x86/mm.c:4930` before overwriting fields) and trace structs (`856,1028,1258,1305`, all fields assigned; `tb_init_done` off by default).
- Leads: none.

## j. 32-bit compat, PV/HVM/PVH differences, and other vCPU state
- Checked `CONFIG_PV32` (off in Qubes `xen/.config`).
- Checked PVH vs HVM vs PV64 stubdom paths: PVH and HVM share `is_hvm_domain(d)` and `paging_mode_translate(d)`; PV64 stubdoms run with `is_pv_vcpu(v)` so `map_domain_page()` uses the PV mapcache (when enabled), while HVM vCPUs use the directmap.
- Checked concurrent guest vCPUs mutating `domain_tot_pages(d)` (`X44-0122-03`) and P2M entries via `XENMEM_add_to_physmap`/`XENMEM_exchange`/`GNTTABOP_map_grant_ref` (`X44-0122-03`, `X44-0122-04`).
- Leads: `X44-0122-03`, `X44-0122-04`, `X44-0122-05`, `X44-0122-06`.

## k. XSM checks for stub domains and driver domains
- Checked `xsm_set_pod_target`/`xsm_get_pod_target` (`XSM_PRIV`, dom0 only), `xsm_memory_adjust_reservation` (`XSM_TARGET`, allows PV64 stubdom on its HVM target), and `xsm_dm_op` (`XSM_DM_PRIV`, allows stubdom `XEN_DMOP_set_mem_type(HVMMEM_ioreq_server)`).
- Checked `populate_physmap` (`memory.c:242,283-288`) permitting a stubdom to invoke `guest_physmap_mark_populate_on_demand` with `order <= MAX_ORDER` on live non-passthrough HVM targets without `XSM_PRIV` or `is_control_domain`.
- Leads: `X44-0122-01`, `X44-0122-06`.

## l. Chunk XSA history (completeness and same-class recurrences)
- Reviewed all 9 XSAs in `xsa-history.tsv`: XSA-14 (`15638f14e9a2`, non-translated guest), XSA-30 (`54c82f996207`, `mark_populate_on_demand` error handling), XSA-150 (`101ce5326686`, eager sweep), XSA-246 (`a1c6c6768971`, shattering loop), XSA-247 (`92790672dedf`, p2m removal check), XSA-378 (`753cb68e6530`, identity mappings), XSA-388 (`8ec13f68e0b0`, intermediate orders in `p2m_pod_cache_add`), XSA-453 (`197ecd838a2a`, inline lock wrappers), XSA-507 (`372497ce42bd`, special pages in `decrease_reservation`).
- XSA-507 guarded `is_special_page()` in `decrease_reservation`, but left `p2m_is_ram()` accepting `p2m_ioreq_server` and `p2m_ram_ro` across `decrease_reservation`, `p2m_pod_zero_check_superpage`, `p2m_pod_zero_check`, and `p2m_pod_emergency_sweep` (same type-filtering class, fixed upstream only after 4.22.0 in `stable-4.22` `7c0d759cd9`).
- Leads: `X44-0122-01`.
