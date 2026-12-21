# XV-011: similar code and variants for leads of XF44-0094..0095 and XF44-0097..0104

None of the 20 leads was `refuted`, so I ran `xenidx.py similar` on all 15 distinct lead functions and two `xenidx.py query` runs per lead (40 queries, 55 index runs in total against `r44` with `-k 12`, saved in `variants/xenidx-runs.txt`), supplemented by full-tree pattern scans across `xen/` for `put_page_from_l1e()` callers, `(_s_)->` `XLAT` assignments, `domain_crash()` early returns, `rcu_lock_domain_by_any_id()` pre-XSM checks, divided `array_index_nospec()` indices, `vcpu_info()` writers, and `->pending` event-channel accesses.

Three new locations were identified, listed first with their verdicts, followed by the checked hits that were set aside.

## LEAD V-011-01 | xen/common/event_channel.c:1466 | do_event_channel_op(EVTCHNOP_reset) and gnttab_get_version() return -ESRCH before XSM_TARGET checks, leaking live foreign domids to any guest

VERDICT V-011-01: code-note

Variant of `X44-0102-03` surfaced by `SIMILAR X44-0095-01` (`gnttab_get_version` / `gnttab_query_size`), `SIMILAR X44-0102-03` (`do_event_channel_op`), and query `X44-0102-03b` (`rcu_lock_domain_by_any_id`).

In `do_event_channel_op()`'s `EVTCHNOP_reset` / `EVTCHNOP_reset_cont` handler (`xen/common/event_channel.c:1458-1474`, chunk `X44-0103`), Xen executes `d = rcu_lock_domain_by_any_id(reset.dom); if ( d == NULL ) return -ESRCH;` before `xsm_evtchn_reset(XSM_TARGET, current->domain, d)` (`:1470`, which returns `-EPERM`). Likewise, `gnttab_get_version()` (`xen/common/grant_table.c:3464-3473`, chunk `X44-0098`, exposed to HVM/PVH via `hvm_grant_table_op()` at `xen/arch/x86/hvm/hypercall.c:49`) returns `-ESRCH` when `rcu_lock_domain_by_any_id(op.dom)` is `NULL` and `-EPERM` at `xsm_grant_query_size(XSM_TARGET, current->domain, d)`. (`gnttab_setup_table()` at `grant_table.c:2098-2109`, `gnttab_query_size()` at `:2183-2194`, and `gnttab_get_status_frames()` at `:3405-3416` similarly report `GNTST_bad_domain` vs `GNTST_permission_denied`, documented in `public/grant_table.h:367-368,465-466`.)

Reach and effect: any unprivileged HVM, PVH or PV64 guest can sweep `domid`s via `EVTCHNOP_reset` or `GNTTABOP_get_version` to distinguish live domains (`-EPERM`) from non-existent ones (`-ESRCH`), with no foreign lock taken and no state modified or memory disclosed (same minor return-code ordering class as `X44-0102-03` and `XV-002` `X44-0016-01`). Unchanged in `r43`, `dev-qubes` (`119f9b8f47`) and `staging`.

## LEAD V-011-02 | xen/arch/x86/time.c:1765 | __update_vcpu_system_time() writes non-atomically to global dummy_vcpu_info.time across domains for unregistered HVM/PVH vCPUs >= 32

VERDICT V-011-02: code-note

Variant of `X44-0101-01` surfaced by query `X44-0101-01a/b` (`vcpu_info_reset`, `vcpu_info_populate`) and the full-tree `vcpu_info()` write scan.

In `__update_vcpu_system_time()` (`xen/arch/x86/time.c:1757-1786`), line 1762 checks only `if ( !v->vcpu_info_area.map ) return;` and not `v->vcpu_info_area.map == &dummy_vcpu_info`. For any HVM or PVH vCPU with `vcpu_id >= XEN_LEGACY_MAX_VCPUS` (`32`) that has not called `VCPUOP_register_vcpu_info`, `u = &vcpu_info(v, time)` (`:1765`) points into the single host-global `dummy_vcpu_info` (`xen/common/domain.c:137,321`), and lines 1775-1781 execute unsynchronized multi-word writes (`u->version = version_update_begin(u->version); *u = _u; u->version = version_update_end(u->version);`) concurrently across pCPUs and domains.

Reach and effect: requires non-default `max_vcpus >= 33` on an HVM or PVH domain (PV vCPUs `>= 32` cannot initialise on `dummy_vcpu_info`, `common/domain.c:2160`). Unlike `evtchn_upcall_pending` (`X44-0004-01`) and `evtchn_pending_sel` (`X44-0101-01` / `V-001B-04`), Xen never consumes `dummy_vcpu_info.time` for guest decisions and `vcpu_info_populate()` zeroes the destination guest area rather than copying `dummy_vcpu_info` (`common/domain.c:2120-2122`), so concurrent writes only tear `dummy_vcpu_info.time.version` and bounce the global cache line. Unchanged in `r43`, `dev-qubes` and `staging`.

## LEAD V-011-03 | xen/common/event_fifo.c:565 | setup_ports() sets evtchn->pending and priority from shared_info without checking evtchn_usable()

VERDICT V-011-03: code-note

Sibling / co-cause of `X44-0104-02` surfaced by `SIMILAR X44-0104-01` rank 12 (`setup_ports`) and the `->pending` scan in `xen/common/event_fifo.c`.

During `EVTCHNOP_init_control`, `setup_ports()` (`xen/common/event_fifo.c:546-570`) loops over `1 <= port < prev_evtchns` up to `port_is_valid(d, port)` and sets `evtchn->pending = true` whenever bit `port` is set in guest-writable `shared_info(d, evtchn_pending)` (`:565-566`), then calls `evtchn_fifo_set_priority(d, evtchn, EVTCHN_FIFO_PRIORITY_DEFAULT)` (`:568`), without checking `evtchn_usable(evtchn)`. A guest that sets pending bits in `shared_info` for `ECS_FREE`, `ECS_RESERVED`, or `xen_consumer` ports before calling `EVTCHNOP_init_control` latches `evtchn->pending = true` on unusable channels, which `add_page_to_event_array()` (`X44-0104-02`, `:685-686`) subsequently enqueues into the caller's own FIFO control block and event array.

Reach and effect: reachable by any HVM, PVH or PV64 guest on `d = current->domain` (`event_fifo.c:574`), and every affected structure belongs strictly to the calling domain. Unchanged in `r43`, `dev-qubes` (which adds `IS_ENABLED(CONFIG_HAS_SHARED_INFO)` at `:576`) and `staging`.

## Checked hits set aside

- `X44-0094-01` / `X44-0094-02` (`put_page_from_l1e` callers): `mod_l1_entry()` (`xen/arch/x86/mm.c:2255`) and `demote_l1_table()` (`mm.c:1856`) are already lead `X44-0112-04`; `ptwr_emulated_update()` (`xen/arch/x86/pv/ro-page-fault.c:212`) is already variant `V-012-10` (`XV-012`); `promote_l1_table()` (`mm.c:1362`) only rolls back references acquired earlier in the same call without modifying PTEs; `shadow_put_page_from_l1e()` is not built (`# CONFIG_SHADOW_PAGING is not set`).
- `X44-0094-03` (`IS_ALIGNED` / `ASSERT_UNREACHABLE`): `create_grant_pv_mapping()` (`pv/grant_table.c:58-63`), `is_aligned()` (`x86_emulate/private.h:811`), `hpet_check_access_length()` (`hvm/hpet.c:138`), and `vpci_access_allowed()` (`drivers/vpci/vpci.c:686`) return error codes without assertions; `shadow/none.c` stubs are unreachable with shadow paging off.
- `X44-0095-01` (`XLAT_*_HNDL_*` writing `(_s_)->`): checked all 26 `(_s_)->` occurrences across `xen/`; `compat/grant_table.c:198,204` is the only post-call `XLAT` macro that writes to `(_s_)->` instead of `(_d_)->`.
- `X44-0095-02` (32-bit compat handle 4 GiB crossing / continuation): sibling compat handlers (`compat_poll`, `compat_memory_op`, `compat_multicall`, `compat_dm_op`, `compat_sched_op`, `hvmemul_linear_to_phys`) are already covered in `XV-002` (`X44-0020-01`, `V-002-01`, `V-002-02`), `X44-0066-01`, and `X44-0116-08`.
- `X44-0097-01` / `X44-0097-03` (`unmap_common` siblings): `shared_entry_header()` / `gnttab_prepare_for_transfer()` use `ACCESS_ONCE(*raw_shah)`; `unmap_and_replace()` (`grant_table.c:1761`) shares the same `unmap_common()` call and `common[i].status` stack array already covered in `X44-0097-03`; all other `domain_crash()` paths in `grant_table.c` (`:1875,1890`) return explicit `int` error codes without copying uninitialized stack fields.
- `X44-0098-01` / `X44-0103-01` (teardown order / locking): `arch_domain_destroy()`, `p2m_teardown()`, `iommu_domain_destroy()`, and `grant_table_destroy()` run in `domain_relinquish_resources()` or `complete_domain_destroy()` after RCU grace completion (`DOMDYING_dead`), when foreign lookups by `domid` already fail.
- `X44-0099-01` / `X44-0099-02` (`_acquire_resource` siblings): `acquire_ioreq_server()` (`xen/common/memory.c:1314` -> `ioreq_server_get_frame()` `xen/common/ioreq.c:791-840`) switches `idx` against two constants (`0` and `1`) under `ioreq_server.lock`; `acquire_vmtrace_buf()` (`memory.c:1350-1371`) adds `mfn_x(mfn) + frame + i` without dereferencing an array. In `gnttab_setup_table()` (`grant_table.c:2145`) and `gnttab_get_status_frames()` (`:3435`), loops begin at `i = 0` on allocated pointers (`shared_raw[0]` / `status[0]`) and invoke a full guest copy on each iteration, so speculative execution cannot step `i` past `max_grant_frames` (`>= 64`).
- `X44-0102-01` / `X44-0102-02` (`event_channel.c` siblings): `alloc_unbound_xen_event_channel()` (`event_channel.c:1517-1555`) is called only from `ioreq_server_add_vcpu()` (after `dm_op` `XSM_DM_PRIV`) and `vm_event_enable()` (after `domctl` `XSM_PRIV`); `evtchn_bind_virq()`, `evtchn_bind_ipi()`, `evtchn_bind_pirq()`, `evtchn_close()`, `evtchn_send()`, `evtchn_bind_vcpu()`, `evtchn_unmask()`, and `evtchn_set_priority()` operate strictly on `current->domain`.
- `X44-0104-01` (divided `array_index_nospec` index): full-tree scan of every `array_index_nospec()` / `array_access_nospec()` with `/` or `>>` in its first argument matched only `event_fifo.c:74` (`X44-0104-01`), `hvm/vmsi.c:431` (correctly bounded by `MAX_MSIX_TABLE_ENTRIES` and re-clamped to `ARRAY_SIZE(entry->gentries)` at `:441`), and `group_from_port()` (`xen/event.h:117`, correctly bounded by `ARRAY_SIZE(d->evtchn_group)`).
