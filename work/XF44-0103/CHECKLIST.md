# Bug-Class Checklist — X44-0103 (`xen/common/event_channel.c:1354-1823`)

Chunk scope: `r44`, `xen/common/event_channel.c:1354-1823` (12 functions: `do_event_channel_op`, `alloc_unbound_xen_event_channel`, `free_xen_event_channel`, `notify_via_xen_event_channel`, `evtchn_check_pollers`, `evtchn_init`, `evtchn_destroy`, `evtchn_destroy_final`, `evtchn_move_pirqs`, `domain_dump_evtchn_info`, `dump_evtchn_info`, `dump_evtchn_info_key_init`).

## a. Sizes, counts, and indices from a guest
- Checked `do_event_channel_op()` (`1355-1514`): `cmd` (`int`) is dispatched via `switch` with `-ENOSYS` default; every `copy_from_guest` / `__copy_to_guest` copies `nr = 1` of the matching struct type; `reset.dom` (`domid_t`) is resolved through `rcu_lock_domain_by_any_id()`.
- Checked `alloc_unbound_xen_event_channel()` (`1517-1555`): `lvcpu` comes from internal callers (`v->vcpu_id` or `0` in `xen/common/ioreq.c:375,384` and `xen/common/vm_event.c:89`); `port` comes from `get_free_port()` bounded by `min(d->max_evtchn_port, max_evtchns(d))` (`event_channel.c:202,258`).
- Checked `free_xen_event_channel()` (`1557-1571`) and `notify_via_xen_event_channel()` (`1574-1602`): signed `int` port arguments convert to unsigned `evtchn_port_t` in `port_is_valid()` / `_evtchn_from_port()`, so negative values exceed `d->valid_evtchns` and fail validation.
- Checked `evtchn_check_pollers()` (`1604-1624`): `bitmap_empty` and `bitmap_for_each` are bounded by `d->max_vcpus` (`1610,1614`); `v->poll_evtchn` (`int`) is tested `<= 0` before unsigned comparison `== port` (`1617`), and `do_poll()` (`xen/common/sched/core.c:1496,1506`) bounds `poll_evtchn` to valid ports (`<= 131071`).
- Checked `evtchn_init()` (`1626-1656`): `d->max_evtchn_port` is clamped with `min_t(unsigned int, max_port, INT_MAX)` (`1629`); `d->poll_mask` size uses `BITS_TO_LONGS(d->max_vcpus)` (`1647`).
- Checked `evtchn_destroy()` (`1658-1691`): descending loop `for ( i = d->valid_evtchns; --i; )` (`1668`) cannot underflow because `evtchn_init()` sets `d->valid_evtchns = EVTCHNS_PER_BUCKET` (`1634`) and preemption writes `i` only when `i && !(i & 0x3f)` (`1676-1679`, so `i >= 64`).
- Checked `evtchn_destroy_final()` (`1694-1713`): loops are bounded by compile-time `NR_EVTCHN_GROUPS` and `BUCKETS_PER_GROUP` (`1699-1706`).
- Checked `evtchn_move_pirqs()` (`1716-1730`): `v->pirq_evtchn_head` and `chn->u.pirq.next_port` (`evtchn_port_t`, `uint32_t`) hold valid bound PIRQ ports without 16-bit truncation.
- Checked `domain_dump_evtchn_info()` (`1733-1792`): loop terminates on `!_evtchn_from_port(d, port)` (`1746-1750`, bounded by `d->valid_evtchns <= 131072`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `do_event_channel_op()` (`1355-1514`): `switch(cmd)` uses no guest-indexed table; `xsm_evtchn_reset()` uses `evaluate_nospec()` inside `xsm_default_action()` (`xen/include/xsm/dummy.h:85,94`).
- Checked all port-to-`struct evtchn` lookups in `alloc_unbound_xen_event_channel()` (`1529`), `notify_via_xen_event_channel()` (`1576,1597`), `evtchn_init()` (`1643`), `evtchn_move_pirqs()` (`1726`), and `domain_dump_evtchn_info()` (`1746`): all go through `evtchn_from_port()` / `_evtchn_from_port()`, which apply `array_index_nospec(p, EVTCHNS_PER_BUCKET)` and `array_access_nospec((d)->evtchn_group, ...)` (`xen/include/xen/event.h:117,165`).
- Checked `notify_via_xen_event_channel()` (`1598`): `rchn->notify_vcpu_id` indexes `rd->vcpu[]` inside `evtchn_port_set_pending()`; `notify_vcpu_id` is set only from `domain_vcpu()` (which applies `array_index_nospec`) in `evtchn_bind_vcpu()` (`1198,1218,1224,1232`).
- Checked `evtchn_check_pollers()` (`1614-1616`): `vcpuid` comes from `d->poll_mask` bounded by `d->max_vcpus`.
- Leads produced: none.

## c. Guest memory double fetch and `copy_*_guest` / `guest_handle_okay`
- Checked every `case` in `do_event_channel_op()` (`1366-1506`): each valid subop performs a single `copy_from_guest(&local, arg, 1)` before invoking its callee. The seven subops returning data (`alloc_unbound`, `bind_interdomain`, `bind_virq`, `bind_ipi`, `bind_pirq`, `status`, `init_control`) then call `__copy_to_guest(arg, &local, 1)` on the exact same handle and struct size, where `copy_from_guest` already ran `access_ok()` on PV and HVM `__raw_copy_to_guest` calls `copy_to_user_hvm()`.
- Checked `EVTCHNOP_reset` / `EVTCHNOP_reset_cont` (`1458-1480`): on continuation, `copy_from_guest(&reset, arg, 1)` re-fetches `reset.dom` from guest memory (`1463`). Modifying `*arg` or unmapping `arg` across preemption can fail the continuation (`-EFAULT`/`-ESRCH`/`-EPERM`), leaving `d->next_evtchn` non-zero on `d`, which affects only subsequent `EVTCHNOP_reset`/`domain_soft_reset` on `d` and not `evtchn_destroy()` or other domains.
- Confirmed no other function in `1354-1823` accesses guest handles directly.
- Leads produced: none.

## d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `do_event_channel_op()` (`1458-1480`): `rcu_lock_domain_by_any_id(reset.dom)` (`1466`) is always paired with `rcu_unlock_domain(d)` (`1474`) before returning or creating a continuation; no lock is held across guest copies.
- Checked `alloc_unbound_xen_event_channel()` (`1524-1552`): holds `write_lock(&ld->event_lock)` before `evtchn_write_lock(chn)` and unlocks in reverse order; increments `ld->xen_evtchns` (`1548`) after `evtchn_write_unlock(chn)` and after `active_evtchns` was incremented in `evtchn_allocate_port()`.
- Checked `free_xen_event_channel()` (`1557-1571`): `smp_rmb()` (`1565`) pairs with `evtchn_destroy()` (`1663-1665,1679`); delegates closing to `evtchn_close(d, port, 0)` under `write_lock(&d->event_lock)`.
- Checked `notify_via_xen_event_channel()` (`1574-1602`): holds `evtchn_read_trylock(lchn)` (`1590`) across `lchn->state == ECS_INTERDOMAIN` check and `evtchn_port_set_pending(rd, rchn->notify_vcpu_id, rchn)` (`1593-1599`), blocking `double_evtchn_lock()` in `evtchn_close()` on either `ld` or `rd` until notification completes.
- Checked `evtchn_check_pollers()` (`1604-1624`): uses atomic `test_and_clear_bit(vcpuid, d->poll_mask)` (`1618`) to serialize wakeup against `do_poll()`.
- Checked `evtchn_destroy()` (`1658-1691`): acquires `read_lock/unlock(&d->event_lock)` as a barrier (`1664-1665`), closes ports `1..d->valid_evtchns-1` via `evtchn_close(d, i, 0)` (`1668-1682`), clears global VIRQ handlers (`1686`), and calls `evtchn_fifo_destroy(d)` at `1688` **without holding `write_lock(&d->event_lock)`** and without resetting `d->evtchn_port_ops`. Checked all other callers of `evtchn_fifo_destroy(d)` (`event_channel.c:1328` in `evtchn_reset()`, `event_fifo.c:646` in `evtchn_fifo_init_control()`): both hold `write_lock(&d->event_lock)`. Checked `do_event_channel_op()` (`1466-1472`) + `evtchn_reset()` (`1281-1335`): `rcu_lock_domain_by_any_id()` returns domains with `d->is_dying == DOMDYING_dying`, `xsm_evtchn_reset(XSM_TARGET)` authorizes `d`'s stub domain (`XSM_DM_PRIV`), and `evtchn_reset()` does not check `d->is_dying`, allowing concurrent `evtchn_fifo_destroy(d)` when `d->controller_pause_count > 0`.
- Checked `evtchn_destroy_final()` (`1694-1713`): called only from `complete_domain_destroy()` (`xen/common/domain.c:1531`) after RCU grace period at `refcnt == 0`, or from `domain_create()` error cleanup before domain publication (`domain.c:1109`).
- Checked `evtchn_move_pirqs()` (`1716-1730`): holds `read_lock(&d->event_lock)` (`1723`) around `pirq_set_affinity()` (`desc->lock`), matching `evtchn_bind_vcpu()` lock order; callers (`xen/common/sched/core.c:834,1199`) release scheduler spinlocks beforehand.
- Checked `domain_dump_evtchn_info()` (`1733-1792`) and `dump_evtchn_info()` (`1794-1806`): hold `rcu_read_lock(&domlist_read_lock)` and `read_lock(&d->event_lock)`, skipping `ECS_FREE` channels (`1752`) so `evtchn_port_print_state()` is not called after `evtchn_destroy()` closes all channels.
- Leads produced: `X44-0103-01`.

## e. Reference counts
- Checked `do_event_channel_op()` (`1466-1474`): `rcu_lock_domain_by_any_id()` is matched by `rcu_unlock_domain()` on every exit path.
- Checked `evtchn_destroy()` (`1686,1688`): `clear_global_virq_handlers(d)` drops `put_domain(d)` outside `global_virq_handlers_lock` and clears slots so repeated calls after `domain_relinquish_resources()` preemption do not double-put; however, the unlocked `evtchn_fifo_destroy(d)` call at `1688` racing with `evtchn_reset()` invokes `unmap_guest_page()` -> `put_page_and_type()` twice on the same guest FIFO control-block and event-array pages.
- Checked `alloc_unbound_xen_event_channel()` (`1526-1551`): `active_evtchns` and `xen_evtchns` counters stay balanced on success and error via `check_free_port()`.
- Leads produced: `X44-0103-01`.

## f. Error paths leaving state half-updated
- Checked `do_event_channel_op()` (`1371,1381,1391,1401,1411,1487`): `__copy_to_guest` failure after a successful allocation/bind/init returns `-EFAULT` while leaving the port or FIFO control block allocated in the caller's domain (`/* Cleaning up here would be a mess! */`), which remains bounded and reclaimed on close/reset/destroy.
- Checked `alloc_unbound_xen_event_channel()` (`1526-1555`): `check_free_port(ld, port)` (`1551`) decrements `active_evtchns` if `xsm_evtchn_unbound()` fails and is a no-op if `get_free_port()` returned a negative errno.
- Checked `evtchn_init()` (`1638-1653`): frees `d->evtchn` on failure without zeroing `d->evtchn` or `d->valid_evtchns`; verified `domain_create()` (`xen/common/domain.c:1053-1055,1106-1113`) sets `INIT_evtchn` only after `evtchn_init()` returns 0, so `evtchn_destroy_final()` is not called on error.
- Checked `evtchn_destroy()` (`1688`): leaves `d->evtchn_port_ops` set to `&evtchn_port_ops_fifo` after `evtchn_fifo_destroy(d)` clears `d->evtchn_fifo` (unlike `evtchn_reset()` which calls `evtchn_2l_init(d)`), relying on all ports `>= 1` being `ECS_FREE` and `d->is_dying` preventing new allocations.
- Leads produced: `X44-0103-01`.

## g. Hypercall continuations and preemption
- Checked `do_event_channel_op()` (`1458-1480`): on `rc == -ERESTART`, drops RCU domain lock first (`1474`) and calls `hypercall_create_continuation(__HYPERVISOR_event_channel_op, "ih", EVTCHNOP_reset_cont, arg)` (`1476-1478`). Checked multicall and HVM32/HVM64/PV64 argument encoding in `xen/arch/x86/hypercall.c:41-92`. Checked direct guest invocation of `EVTCHNOP_reset_cont` (cmd 14) and guest mutation of `*arg` across preemption: `evtchn_reset()` returns `-EBUSY` if `d->next_evtchn == 0`, checks `active_evtchns > xen_evtchns` before destroying FIFO, and any stuck `d->next_evtchn` affects only future `EVTCHNOP_reset`/`domain_soft_reset` on `d`.
- Checked `evtchn_destroy()` (`1668-1682`): preempts every 64 ports when `d->is_dying != DOMDYING_dead`, storing `d->valid_evtchns = i` before returning `-ERESTART`; `domain_kill()` (`xen/common/domain.c:1330-1332`) propagates `-ERESTART`.
- Checked loops in `evtchn_check_pollers()` (`1614`, bounded by `d->max_vcpus`), `evtchn_destroy_final()` (`1699-1706`, bounded by `NR_EVTCHN_GROUPS * BUCKETS_PER_GROUP`), `evtchn_move_pirqs()` (`1724`, bounded by `d->nr_pirqs`), and `domain_dump_evtchn_info()` (`1744`, dom0/console debug-key only).
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Checked `free_xen_event_channel()` (`1566`): `BUG_ON(!d->is_dying)` when `!port_is_valid(d, port)`; verified x86 callers (`xen/common/ioreq.c:403,430,432,457,459`, `xen/common/vm_event.c:201`) only pass previously allocated Xen-consumer ports under their own locks.
- Checked `notify_via_xen_event_channel()` (`1586,1595`): `ASSERT(ld->is_dying)` and `ASSERT(consumer_is_xen(lchn))` are compiled out under `# CONFIG_DEBUG is not set`, and `ioreq_server_deinit()` disables/pauses the domain before freeing ports.
- Checked `evtchn_destroy()` (`1663,1684`): `BUG_ON(!d->is_dying)` is satisfied by `domain_kill()` (`domain.c:1320`) and `domain_create()` error path (`domain.c:1086`); `ASSERT(!d->active_evtchns)` holds after closing ports `1..valid_evtchns-1` with new allocations blocked by `d->is_dying`.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked all seven `__copy_to_guest()` sites in `do_event_channel_op()` (`1371,1381,1391,1401,1411,1437,1487`): every local struct (`evtchn_alloc_unbound`, `evtchn_bind_interdomain`, `evtchn_bind_virq`, `evtchn_bind_ipi`, `evtchn_bind_pirq`, `evtchn_status`, `evtchn_init_control`) is fully populated from guest memory by `copy_from_guest()` first, including struct padding (`evtchn_status` bytes 2-3 and unused union bytes, `evtchn_bind_interdomain` bytes 2-3, `evtchn_init_control._pad[7]`), so no uninitialized Xen stack memory is copied back.
- Confirmed no other function in the chunk copies data to guest memory.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
- Checked `xen/include/hypercall-defs.c:248,269`, `xen/arch/x86/compat.c:53-79`, `xen/include/xlat.lst:67-81`, and `xen/common/compat/xlat.c:33-71`: `do_event_channel_op()` handles PV64, HVM64, and HVM32 (`CONFIG_COMPAT=y`, `CONFIG_PV32=n`) directly with compile-time layout checks (`CHECK_evtchn_*`); legacy `do_event_channel_op_compat()` is PV-only and restricts `op.cmd` to the 10 legacy ops (excluding `EVTCHNOP_reset[_cont]`).
- Checked PV vs HVM/PVH differences in `alloc_unbound_xen_event_channel()`, `free_xen_event_channel()`, and `notify_via_xen_event_channel()`: reached via `ioreq` for HVM domains with stub domains, not PVH AppVMs; `evtchn_move_pirqs()` applies to domains with bound PIRQs (driver domains and dom0).
- Checked cross-vCPU state in `evtchn_check_pollers()` (`d->poll_mask`, `v->poll_evtchn`), `notify_via_xen_event_channel()` (`rchn->notify_vcpu_id`), and `do_event_channel_op(EVTCHNOP_reset)` (concurrent vCPUs or stubdom targeting paused HVM domain).
- Leads produced: `X44-0103-01`.

## k. XSM checks for stub domains and driver domains
- Checked `do_event_channel_op()` (`1470`): `xsm_evtchn_reset(XSM_TARGET, current->domain, d)` resolves under `# CONFIG_XSM is not set` (`xen/include/xsm/dummy.h:84-96,331-336`) to allow `current->domain == d`, `current->domain->target == d` (stub domain targeting its HVM domain via `XSM_DM_PRIV`), or control domain. Combined with missing `d->is_dying` check in `evtchn_reset()` and unlocked `evtchn_fifo_destroy()` in `evtchn_destroy()`, this allows a stub domain to race its target domain's teardown.
- Checked `alloc_unbound_xen_event_channel()` (`1531`): `xsm_evtchn_unbound(XSM_TARGET, ld, chn, remote_domid)` matches the `XSM_DM_PRIV` privilege already enforced by `do_dm_op()` (`XEN_DMOP_create_ioreq_server`).
- Leads produced: `X44-0103-01`.

## l. XSA history of `xen/common/event_channel.c`
- Reviewed `xsa-history.tsv` entries for `xen/common/event_channel.c`: `XSA-46`, `XSA-47`, `XSA-221`, `XSA-340`, `XSA-342`, `XSA-343`, `XSA-344`, `XSA-453`, `XSA-496`.
- Checked `XSA-221` (NULL deref on invalid ports) and `XSA-340` (barriers around port allocation/access) across `alloc_unbound_xen_event_channel()`, `free_xen_event_channel()`, `notify_via_xen_event_channel()`, `evtchn_destroy()`, and `domain_dump_evtchn_info()`.
- Checked `XSA-344` (`8fe7b5f9960f`, `2785b2a9e0`, preemption in `evtchn_destroy()` and `evtchn_reset()`) in `do_event_channel_op()` (`1476-1478`) and `evtchn_destroy()` (`1676-1681`); preemption in `evtchn_destroy()` also keeps `d` in `DOMDYING_dying` longer while still reachable via `rcu_lock_domain_by_any_id()`.
- Checked `XSA-343` (`e045199c7c`, `8d385b247b`, races with `evtchn_reset()`): XSA-343 serialized `evtchn_fifo_destroy(d)` under `write_lock(&d->event_lock)` in `evtchn_reset()`, but left `evtchn_destroy()` calling `evtchn_fifo_destroy(d)` at `1688` without `d->event_lock` and left `evtchn_reset()` without a `d->is_dying` check.
- Checked `XSA-453` (`197ecd838a`, `always_inline` lock wrappers) on `evtchn_read_trylock` / `evtchn_write_lock` uses in this chunk.
- Leads produced: `X44-0103-01`.
