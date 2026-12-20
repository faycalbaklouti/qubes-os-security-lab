# Bug-Class Checklist — C-0002 (`calib/2/xen/common/event_channel.c:1-1352`)

## Scope Note Check (`scope.tsv`)
- `scope.tsv` lists `xen/common/event_channel.c` as class `G` with reachability note: `"event channel hypercalls and the 2-level and FIFO ABIs, used by every qube"`.
- Checked against `calib/2/xen/common/event_channel.c:1-1352` and context tree `r44`:
  - Class `G` is accurate: every qube type under Qubes OS defaults (PVH, HVM, PV64 stubdom, driver domain) invokes `do_event_channel_op()` (and PV/HVM guests can also invoke `do_event_channel_op_compat()`).
  - Minor precision notes on the reachability text:
    1. The 2-level and FIFO ABI implementations live in `xen/common/event_2l.c` and `xen/common/event_fifo.c`; `event_channel.c` dispatches into them through `d->evtchn_port_ops` and `evtchn_fifo_*()`.
    2. Two functions in lines 1-1352 are not reachable by untrusted guests under Qubes defaults: `set_global_virq_handler()` (1012-1073, dom0-only via `XEN_DOMCTL_set_virq_handler` gated by `xsm_domctl(XSM_PRIV)`) and `evtchn_virq_enabled()` (905-914, hardware MCE/CMCI handlers only via `dom0_vmce_enabled()`).
    3. One function is not built in the Qubes release configuration (`CONFIG_DEBUG` is not set): `old_state()` (59-66, only referenced inside `ASSERT()` in `evtchn_write_unlock()`).

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest
- Checked `port`, `rport`, `lport`, `virq`, `vcpu`, `pirq`, `priority`, and bucket/group indexing in `_evtchn_from_port` (151-155), `alloc_evtchn_bucket` (166-189), `evtchn_allocate_port` (200-249), `get_free_port` (251-269), `evtchn_bind_interdomain` (386-472), `evtchn_bind_virq` (475-557), `evtchn_bind_ipi` (560-595), `evtchn_bind_pirq` (625-700), `evtchn_close` (703-844), `evtchn_send` (846-903), `evtchn_status` (1123-1186), `evtchn_bind_vcpu` (1189-1247), `evtchn_unmask` (1250-1265), `evtchn_reset` (1280-1334), and `evtchn_set_priority` (1336-1352).
- `evtchn_port_t` is `uint32_t`. Where passed as `int` (`evtchn_close` line 703, `evtchn_status` line 1127), negative values convert to `uint32_t >= 0x80000000` in `_evtchn_from_port()` and fail `port_is_valid()` (`p >= valid_evtchns`, where `valid_evtchns <= 131072`).
- `evtchn_allocate_port()` enforces `port > d->max_evtchn_port || port >= max_evtchns(d)` (`<= 131072`), keeping `alloc_port / EVTCHNS_PER_GROUP < NR_EVTCHN_GROUPS` (4) and bucket/slot indices in bounds.
- `get_free_port()` terminates at `max_evtchns(d)` (`-ENOSPC != -EBUSY`), preventing signed `int port` overflow even when `d->max_evtchn_port == INT_MAX`.
- `virq` in `evtchn_bind_virq()` is checked `< 0 || >= NR_VIRQS` (24). `vcpu` is validated via `domain_vcpu(d, vcpu)` (`< d->max_vcpus`, non-NULL), fitting in `unsigned short notify_vcpu_id`. `pirq` in `evtchn_bind_pirq()` is unsigned and checked `>= d->nr_pirqs`. `priority` in `evtchn_set_priority()` is checked `> EVTCHN_FIFO_PRIORITY_MIN` (15) in `evtchn_fifo_set_priority()`.
- Finding: No overflow, truncation, signedness, or off-by-one defects found.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing site in lines 1-1352 and inline helpers in `xen/include/xen/event.h` and `xen/include/xen/sched.h`:
  - `evtchn_bind_virq()` (493): clamps `virq` with `array_index_nospec(virq, ARRAY_SIZE(v->virq_to_evtchn))` before indexing `global_virq_handlers[virq]` (via `get_global_virq_handler`) and `v->virq_to_evtchn[virq]`.
  - `domain_vcpu()` (`sched.h:1091`): uses `array_index_nospec(vcpu_id, d->max_vcpus)` in `evtchn_bind_virq()`, `evtchn_bind_ipi()`, and `evtchn_bind_vcpu()`. `evtchn_bind_vcpu()` uses `v->vcpu_id`; `evtchn_bind_ipi()` stores `vcpu` only after `write_lock(&d->event_lock)` (`block_lock_speculation()`).
  - `evtchn_from_port()` (`event.h:150-156`): uses `array_index_nospec(p, EVTCHNS_PER_BUCKET)` for bucket 0 and `array_access_nospec(d->evtchn_group, p / EVTCHNS_PER_GROUP)` for higher ports; remaining modular arithmetic stays strictly within allocated array sizes (`BUCKETS_PER_GROUP`, `EVTCHNS_PER_BUCKET`).
  - `set_global_virq_handler()` (1024, 1047) indexes `global_virq_handlers[virq]` without `array_index_nospec`, but is dom0-only (`XSM_PRIV`).
  - `xsm_default_action()` (`dummy.h:84-96`) uses `evaluate_nospec` on `src == target` and `src->target == target`.
- Finding: No guest-reachable speculative array-index defects found.

### (c) Double fetch and guest memory copy helpers
- Checked all guest memory access in callers (`do_event_channel_op` lines 1353-1522 and `do_event_channel_op_compat` in `xen/arch/x86/compat.c:53-79`) and chunk functions (1-1352).
- The chunk itself does not directly call `copy_from_guest` / `copy_to_guest`; `do_event_channel_op()` copies each operation struct once into a local stack variable via `copy_from_guest()` before invoking the chunk handlers, and copies back via `__copy_to_guest()` (handle already bounds-checked by `copy_from_guest()`).
- Exception noted in `do_event_channel_op()` for `EVTCHNOP_reset` continuations (`EVTCHNOP_reset_cont`, line 1468): on continuation, `copy_from_guest(&reset, arg, 1)` re-fetches `reset.dom` from guest memory. Mutating `arg->dom` across continuation can abort resumption (`-ESRCH`/`-EPERM`), leaving `d->next_evtchn` non-zero on the caller's own domain, which only affects future `EVTCHNOP_reset`/`domain_soft_reset` on that guest (not `evtchn_destroy` or other domains).
- Finding: No security-impacting double fetch or unchecked guest handle access in chunk functions.

### (d) Locking, RCU, teardown races, and use-after-free
- Audited lock hierarchy (`d->event_lock` in pointer order -> `evtchn->lock` in address order -> `v->virq_lock` / `desc->lock` / FIFO `q->lock`), IRQ safety, RCU domains, and global state (`dom_state_changed`, `global_virq_handlers`, `xen_consumers`).
- **FOUND — LEAD C-0002-01 (high confidence)** in `evtchn_bind_virq()` at `calib/2/xen/common/event_channel.c:526`:
  - `domain_deinit_states(d)` (`xen/common/domain.c:169-174`, `XVFREE(dom_state_changed)`) is called unconditionally when `evtchn_get_port(d, port)` returns `< 0` (e.g., `-ENOSPC`), without checking `if ( virq == VIRQ_DOM_EXC )`.
  - Any untrusted guest can invoke this while holding only `write_lock(&domU->event_lock)`, freeing and NULLing the host-global `dom_state_changed` bitmap without holding the `VIRQ_DOM_EXC` handler's (`dom0`'s) `event_lock` (`lock_dom_exc_handler()`).
  - Races with `domain_changed_state()` and `get_domain_state()` (use-after-free read/write on `dom_state_changed`), races with concurrent callers of `XVFREE()` (double-free in `xvfree()`), and permanently NULLs `dom_state_changed` while dom0 still has `VIRQ_DOM_EXC` bound.
- **FOUND — LEAD C-0002-02 (low confidence)** in `evtchn_alloc_unbound()` at `calib/2/xen/common/event_channel.c:329-341`:
  - Acquires `write_lock(&d->event_lock)` on an arbitrary foreign domain `d` (e.g., `dom0`) and runs `evtchn_get_port(d, port)` before `xsm_evtchn_unbound()` rejects the unauthorized caller.
- Verified clean:
  - `evtchn_write_lock` / `evtchn_read_trylock`: IRQ-context callers (`send_guest_pirq`, `send_guest_vcpu_virq`, `send_guest_domain_virq`) use `evtchn_read_trylock` (`_read_trylock` never touches `lock->lock` spinlock), avoiding IRQ deadlock with `queue_write_lock_slowpath`; same-CPU re-entrant `read_trylock` during `evtchn_bind_pirq` / `evtchn_free` is safe because `virq_to_evtchn`/`pirq->evtchn` are cleared before `evtchn_free` and `chn->state == ECS_FREE` blocks `evtchn_usable`.
  - `evtchn_close()` retry path (`again:`, lines 713-807): drops `d1->event_lock`, locks `d2->event_lock` (`d2 < d1`), re-locks `d1->event_lock`, and handles every possible state transition of `chn1` (including `consumer_is_xen`, `ECS_FREE`, different `remote_dom`, loopback `d1 == d2`) while unlocking cleanly at `out:`.
  - `evtchn_send()` (846-903): holds `evtchn_read_lock(lchn)` across `evtchn_port_set_pending(rd, ...)`, blocking `double_evtchn_lock(rchn, lchn)` in `evtchn_close(rd, rport)` and `evtchn_destroy(rd)`. For Xen-consumed `rchn`, takes `rcu_lock_domain(rd)` before dropping `lchn` read lock.
  - `evtchn_reset()` (1280-1334): calls `evtchn_fifo_destroy(d)` only under `write_lock(&d->event_lock)` after `d->active_evtchns <= d->xen_evtchns`, when every non-Xen port has passed through `evtchn_close` (`evtchn_write_lock`) and `evtchn_usable()` is false for all remaining ports.

### (e) Reference counts (`get_domain`/`put_domain`, `rcu_lock_domain`/`rcu_unlock_domain`, counters)
- Checked `rcu_lock_domain_by_any_id` / `rcu_unlock_domain` in `evtchn_alloc_unbound` (325/359), `evtchn_bind_interdomain` (395/469), `evtchn_status` (1131/1138/1183), and `rcu_lock_domain` / `rcu_unlock_domain` in `evtchn_close` (783/837, including `d1 == d2`) and `evtchn_send` (881/884). All balanced on every exit path.
- Checked `get_domain` / `put_domain` in `lock_dom_exc_handler` / `unlock_dom_exc_handler` (1105/1120, balanced), `clear_global_virq_handlers` (1093, balanced outside spinlock), and `set_global_virq_handler` (1027/1070).
  - Non-security dom0-only defect noted in `set_global_virq_handler()` (1024-1070, `unreachable` by untrusted guests): if `global_virq_handlers[virq] == NULL` and dom0 calls `XEN_DOMCTL_set_virq_handler` with `d == hardware_domain`, line 1024 is false, line 1027 takes `get_domain(d)`, lines 1047-1051 see `old == NULL` and `hdl == d`, and `put_domain` is never called, leaking 1 domain reference on `hardware_domain`.
- Checked `d->active_evtchns` and `d->xen_evtchns` across `evtchn_allocate_port`, `check_free_port`, `evtchn_free`, and all callers: exact and balanced on every success and error path.

### (f) Error paths leaving state half-updated
- Checked every error path in `alloc_evtchn_bucket`, `evtchn_allocate_port`, `evtchn_alloc_unbound`, `evtchn_bind_interdomain`, `evtchn_bind_virq`, `evtchn_bind_ipi`, `evtchn_bind_pirq`, `evtchn_close`, `set_global_virq_handler`, `evtchn_reset`.
- **FOUND — LEAD C-0002-01 (high confidence)** in `evtchn_bind_virq()` (522-528): error path on `evtchn_get_port() < 0` unconditionally executes `domain_deinit_states(d)` even when `virq != VIRQ_DOM_EXC` and `domain_init_states()` was never called, corrupting global hypervisor state owned by dom0.
- **FOUND — LEAD C-0002-02 (low confidence)** in `evtchn_alloc_unbound()` (331-342): `evtchn_get_port()` can allocate a new bucket/group and advance `d->valid_evtchns` on a foreign domain before `xsm_evtchn_unbound()` returns `-EPERM`; `check_free_port()` reverts `active_evtchns`, while the allocated bucket/group remains attached to the target domain until domain destruction (bounded to one bucket per domain).
- Other error paths clean: `evtchn_bind_pirq()` clears `info->evtchn = 0`, calls `pirq_cleanup_check()`, and rolls back `active_evtchns` via `check_free_port()`; `alloc_evtchn_bucket()` calls `free_evtchn_bucket()` on failure; `evtchn_allocate_port()` leaves partially allocated group pointers safely reclaimable by `evtchn_destroy_final()`.

### (g) Hypercall continuations and preemption
- Checked loops in `get_free_port` (258), `evtchn_allocate_port` (216), `clear_global_virq_handlers` (1082), `evtchn_reset` (1308).
- `get_free_port()`: bounded by `min(d->max_evtchn_port, max_evtchns(d))` (1023 for domU under libxl defaults; at most 131,072 in FIFO mode).
- `evtchn_allocate_port()`: from x86 guests `port` comes sequentially from `get_free_port()`, so at most one 64-port bucket is allocated per call.
- `clear_global_virq_handlers()`: fixed `NR_VIRQS` (24) iterations.
- `evtchn_reset()`: preempts every 64 ports (`!(i & 0x3f) && hypercall_preempt_check()`), stores `d->next_evtchn = i`, and returns `-ERESTART`. No guest-controlled counter can cause unbounded non-preemptible execution. Direct guest invocation of `EVTCHNOP_reset_cont` (cmd 14) or mutating `arg->dom` across continuations can serialize/abort only the caller's own reset state.

### (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every `ASSERT()`, `BUG()`, and `BUG_ON()` in lines 1-1352 (`CONFIG_DEBUG` is off in Qubes release builds, so `ASSERT()` compiles out):
  - `evtchn_write_unlock()` (71): `ASSERT(old_state ...)` — verified all 7 callers uphold the invariant.
  - `get_xen_consumer()` (115): `BUG_ON(i >= ARRAY_SIZE(xen_consumers))` — kernel function pointers only (only `default_xen_notification_fn` on x86); unreachable by guest.
  - `get_virq_type()` (147): `ASSERT(virq < NR_VIRQS)` — guest `virq` is bounds-checked before call in `evtchn_bind_virq()`.
  - `double_evtchn_lock()` (367): `ASSERT(lchn != rchn)` — guaranteed distinct in both callers (`ECS_FREE` vs `ECS_UNBOUND`, and bound interdomain pair).
  - `evtchn_close()` (769): `ASSERT(virq_to_evtchn[...] == port1)` — holds under `write_lock(&d1->event_lock)`.
  - `evtchn_close()` (810-812): `BUG_ON(!chn2)`, `BUG_ON(chn2->state != ECS_INTERDOMAIN)`, `BUG_ON(chn2->u.interdomain.remote_dom != d1)` — maintained symmetrically under both domains' `event_lock` in `evtchn_bind_interdomain()` and `evtchn_close()`; `evtchn_destroy()` only shrinks `valid_evtchns` after closing ports `>= i`.
  - `evtchn_close()` (826) & `evtchn_status()` (1175): `default: BUG();` — `chn->state` is strictly hypervisor-controlled (`ECS_FREE..ECS_IPI`).
  - `send_guest_vcpu_virq` (924), `send_guest_domain_virq` (951), `send_global_virq` (1007): `ASSERT(get_virq_type(...))` — kernel constants only.
  - `send_guest_pirq()` (990): `BUG_ON(!is_hvm_domain(d))` when `pirq == NULL || pirq->evtchn == 0` — PV callers (`do_IRQ_guest`) synchronize with `pirq_guest_unbind()` before `evtchn_close()` clears `pirq->evtchn`, and `evtchn_bind_pirq()` sets `info->evtchn` before `pirq_guest_bind()`.
  - Note: in `domain_deinit_states(d)` (`xen/common/domain.c:171`, reached by LEAD C-0002-01), `ASSERT(rw_is_write_locked_by_me(&d->event_lock))` passes even in debug builds because `d` is the untrusted caller rather than the `VIRQ_DOM_EXC` handler.
- Finding: No guest-triggerable `BUG()`/`BUG_ON()`/`panic()` directly in the chunk (though LEAD C-0002-01 can crash the host via heap UAF / double-free in `xvfree()`).

### (i) Uninitialized data copied to a guest
- Checked every public output struct written by chunk functions (`evtchn_alloc_unbound_t`, `evtchn_bind_interdomain_t`, `evtchn_bind_virq_t`, `evtchn_bind_ipi_t`, `evtchn_bind_pirq_t`, `evtchn_status_t`):
  - `do_event_channel_op()` always executes `copy_from_guest(&local_struct, arg, 1)` BEFORE calling the handler and `__copy_to_guest(arg, &local_struct, 1)` on success.
  - Any struct padding (e.g., 2 bytes after `domid_t` in `evtchn_bind_interdomain` and `evtchn_status`, and unused union bytes in `evtchn_status.u`) therefore retains the guest's own input bytes, never uninitialized Xen stack memory.
- Finding: Clean.

### (j) 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- `CONFIG_COMPAT=y` is enabled in Qubes `xen/.config` (for 32-bit HVM guests; `CONFIG_PV32` is disabled).
- `xen/common/compat/xlat.c:33-71` statically asserts (`CHECK_evtchn_op`, `CHECK_evtchn_expand_array`, `CHECK_evtchn_init_control`, `CHECK_evtchn_reset`, `CHECK_evtchn_set_priority`) that all `evtchn_*` structures are layout-identical between 32-bit and 64-bit ABIs; `hypercall-defs.c:269` dispatches both directly to `do_event_channel_op()`.
- `BITS_PER_EVTCHN_WORD(d)` uses `has_32bit_shinfo(d)` (1024 ports for 32-bit 2-level vs 4096 for 64-bit 2-level), enforced in `evtchn_allocate_port()` via `max_evtchns(d)`.
- PV vs HVM vs PVH:
  - PVH has `is_hvm_domain(d) == true` and `has_pirq(d) == false`. `evtchn_bind_pirq()` does not check `has_pirq(d)`, so a PVH guest can allocate `struct pirq` slots up to `d->nr_pirqs`, but `pirq_guest_bind()` and `arch_evtchn_bind_pirq()` are skipped (`domain_pirq_to_irq == 0`) and `evtchn_close()` cleans them up via `pirq_cleanup_check()`.
  - HVM driver domains (`sys-net`, `sys-usb`) use `arch_evtchn_bind_pirq()` (`map_domain_emuirq_pirq(..., IRQ_PT)` + MSI unmask) and `unmap_domain_pirq_emuirq()` on close; checked clean.
- Other vCPUs: `evtchn_bind_vcpu()` updates `chn->notify_vcpu_id` (aligned 16-bit store of validated `v->vcpu_id`) without `chn->lock`; concurrent `evtchn_send()` / `evtchn_unmask()` / `send_guest_*()` read valid vCPU indices and FIFO delivery handles queue migration safely via `lastq` retry.
- Finding: Clean.

### (k) XSM checks (stub domains and driver domains under default `CONFIG_XSM=n`)
- Under Qubes defaults (`CONFIG_XSM` not set), `xen/include/xsm/dummy.h` governs:
  - `XSM_TARGET` allows `src == target`, `src->target == target` (stubdom -> its target HVM domain), or `is_control_domain(src)` (dom0).
  - `XSM_PRIV` allows only `is_control_domain(src)` (dom0).
  - `XSM_HOOK` allows any domain.
- Checked all XSM call sites in lines 1-1352:
  - `evtchn_alloc_unbound()` (340): calls `xsm_evtchn_unbound(XSM_TARGET, d, chn, alloc->remote_dom)` **after** `write_lock(&d->event_lock)` and `evtchn_get_port(d, port)` — reported as **LEAD C-0002-02 (low)**.
  - `evtchn_bind_interdomain()` (438): `xsm_evtchn_interdomain(XSM_HOOK, ...)` — authorization is enforced by `rchn->state == ECS_UNBOUND && rchn->u.unbound.remote_domid == ld->domain_id`.
  - `evtchn_send()` (864): `xsm_evtchn_send(XSM_HOOK, ...)`.
  - `evtchn_status()` (1144): `xsm_evtchn_status(XSM_TARGET, d, chn)` runs after `_evtchn_from_port(d, port)`, leaking coarse 64-port `valid_evtchns` of foreign domains (`-EINVAL` vs `-EPERM`) without write-locking or mutating target state (minor side-info, below security-lead bar).
  - `evtchn_reset()` (called from `do_event_channel_op` line 1473): `xsm_evtchn_reset(XSM_TARGET, current->domain, d)` runs before `evtchn_reset(d, ...)`, and remote reset also requires `d->controller_pause_count > 0`.
  - `set_global_virq_handler()` (called from `do_domctl` line 897): `xsm_domctl(XSM_PRIV)` blocks guests, stubdoms, and driver domains.
- Finding: LEAD C-0002-02 (low) in `evtchn_alloc_unbound()`; no stubdom or driver-domain privilege escalation found.
