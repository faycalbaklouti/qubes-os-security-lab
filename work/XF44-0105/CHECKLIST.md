# Bug-Class Checklist: X44-0105 (`xen/include/xen/event.h:1-309`)

Chunk: `X44-0105` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | File: `xen/include/xen/event.h:1-309` (13 inline functions, 4 macros, declarations).

Note on `scope.tsv` reachability: `class = G` ("event channel hypercalls and the 2-level and FIFO ABIs, used by every qube") matches the code. HVM, PVH, PV64 stub domains, and driver domains all reach `event.h` through `do_event_channel_op`, `SCHEDOP_poll` (`do_poll` -> `evtchn_port_poll`), and event delivery (`evtchn_port_set_pending`). One per-function detail: `evtchn_port_is_masked` (lines 275-287) is only reachable via `PHYSDEVOP_IRQ_UNMASK_NOTIFY` (`pirq_guest_unmask`), which `hvm_physdev_op` rejects with `-ENOSYS` for HVM/PVH guests and allows for PV64 guests (stub domains).

## a. Sizes, counts, and indices from a guest
- Checked `port_is_valid` (`event.h:146-159`): `p` is unsigned `evtchn_port_t` (`uint32_t`) and `d->valid_evtchns` is `unsigned int` (32-bit unsigned). Comparison `p >= read_atomic(&d->valid_evtchns)` (line 148) rejects negative `int` ports promoted from callers (`evtchn_close`, `free_xen_event_channel`) and off-by-one `p == d->valid_evtchns`.
- Checked `group_from_port` (`event.h:116-117`), `bucket_from_port` (`event.h:118-119`), and `evtchn_from_port` (`event.h:161-167`): power-of-2 constants `EVTCHNS_PER_BUCKET`, `BUCKETS_PER_GROUP` (512), and `EVTCHNS_PER_GROUP` (`BUCKETS_PER_GROUP * EVTCHNS_PER_BUCKET`) ensure `(p % EVTCHNS_PER_GROUP) / EVTCHNS_PER_BUCKET` stays within `[0, BUCKETS_PER_GROUP - 1]` and `p % EVTCHNS_PER_BUCKET` stays within `[0, EVTCHNS_PER_BUCKET - 1]` for all `uint32_t` inputs.
- Checked `evtchn_port_set_pending` (`event.h:248-254`): indexes `d->vcpu[vcpu_id]` using `v->vcpu_id` or `evtchn->notify_vcpu_id` (`unsigned short`, sufficient for `MAX_VIRT_CPUS = 8192`), which is initialized to `0` and updated only after `domain_vcpu(d, vcpu_id) != NULL` (`event_channel.c:497,568,1198`).
- Checked `evtchn_port_is_masked` (`event.h:275-287`): sole caller `pirq_guest_unmask` passes `pirqs[i]->evtchn` (type `evtchn_port_t`, only ever `0` or an allocated port from `get_free_port()`).
- Checked `evtchn_port_poll` (`event.h:290-307`): guest-supplied `port` is checked with `port_is_valid(d, port)` before `evtchn_from_port(d, port)`.
- Leads produced: none.

## b. Guest-controlled array indices without nospec hardening
- Checked `group_from_port` (`event.h:117`): uses `array_access_nospec((d)->evtchn_group, (p) / EVTCHNS_PER_GROUP)` (with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`).
- Checked `evtchn_from_port` (`event.h:165`): uses `array_index_nospec(p, EVTCHNS_PER_BUCKET)` on the `p < EVTCHNS_PER_BUCKET` fast path; on the slow path (`bucket_from_port(d, p) + (p % EVTCHNS_PER_BUCKET)`), the bucket index and element offset are bitmask/shift operations over power-of-2 sizes and cannot exceed `[0, BUCKETS_PER_GROUP - 1]` or `[0, EVTCHNS_PER_BUCKET - 1]` even speculatively, while unallocated group/bucket pointers are `NULL` (page 0, unmapped) and `(EVTCHNS_PER_BUCKET - 1) * sizeof(struct evtchn) < PAGE_SIZE`.
- Checked `port_is_valid` (`event.h:146-159`): does not use `evaluate_nospec`, but every downstream array access from `p` in `evtchn_from_port` is clamped as above, and callers acquire `evtchn_read_lock` (`read_lock` -> `block_lock_speculation()` under `CONFIG_SPECULATIVE_HARDEN_LOCK=y`) or `write_lock(&d->event_lock)` (`block_lock_speculation()`) before dereferencing event-channel ops.
- Checked `evtchn_read_lock` (`event.h:121-124`) and `evtchn_read_trylock` (`event.h:126-129`): both marked `static always_inline`, ensuring `block_lock_speculation()` and `lock_evaluate_nospec()` are inlined at call sites.
- Checked `evtchn_port_set_pending` (`event.h:253`): `vcpu_id` is not a raw unchecked guest index (sourced from `notify_vcpu_id` validated through `domain_vcpu()`, which uses `array_index_nospec`, or from `v->vcpu_id`).
- Leads produced: none.

## c. Guest memory double fetches and unchecked guest handles
- Checked all 13 functions and 4 macros in `event.h:1-309`: none call `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`.
- Checked `wait_on_xen_event_channel` (`event.h:188-202`): evaluates `condition` twice across `set_bit(_VPF_blocked_in_xen)` and `smp_mb()` by design; its only caller (`xen/common/ioreq.c:186-189`) captures `p->state` into local `state` with `smp_rmb()` and validates `state` in the enclosing loop/switch.
- Leads produced: none.

## d. Locking, ordering, RCU, teardown, and use-after-free
- Checked `evtchn_read_lock` / `evtchn_read_trylock` / `evtchn_read_unlock` (`event.h:121-134`): non-IRQ callers use `evtchn_read_lock`; IRQ-capable callers (`send_guest_vcpu_virq`, `send_guest_domain_virq`, `send_guest_pirq`, `notify_via_xen_event_channel`, `dump_irqs`) use `evtchn_read_trylock`, avoiding deadlock with `evtchn_write_lock` (which leaves IRQs enabled) and matching the free/unbound exclusive-lock invariant (`event_channel.c:44-48,71-72`). All lock/unlock pairs match across every caller path, including early unlock in `evtchn_send` (`event_channel.c:882-885`).
- Checked `port_is_valid` (`event.h:146-159`): `read_atomic(&d->valid_evtchns)` followed by `smp_rmb()` pairs with `smp_wmb()` and `write_atomic(&d->valid_evtchns, alloc_port)` in `evtchn_allocate_port()` (`event_channel.c:240-242`). Buckets are freed only in `evtchn_destroy_final()` after domain lookup is impossible, so `evtchn_destroy()` reducing `d->valid_evtchns` on preemption does not cause UAF.
- Checked `evtchn_usable` (`event.h:173-185`) and `evtchn_port_ops` dispatch (`event.h:242-307`):
  - `evtchn_port_init` (`event.h:242-246`) and `evtchn_port_clear_pending` (`event.h:256-261`) are called only under both `write_lock(&d->event_lock)` and `evtchn_write_lock(chn)`.
  - `evtchn_port_set_pending` (`event.h:248-254`), `evtchn_is_pending` (`event.h:263-267`), `evtchn_is_masked` (`event.h:269-273`), `evtchn_port_is_masked` (`event.h:275-287`), and `evtchn_port_poll` (`event.h:290-307`) guard `d->evtchn_port_ops` dispatch with `evtchn_usable(evtchn)` under `evtchn->lock`, `d->event_lock`, or peer `lchn->lock` (which blocks peer `evtchn_close` via `double_evtchn_lock`).
  - Verified FIFO-to-2L reset (`evtchn_reset`, `event_channel.c:1319-1332`): requires `d->active_evtchns <= d->xen_evtchns` under `write_lock(&d->event_lock)`, which cannot hold while any non-Xen channel has `state > ECS_RESERVED` under a reader lock.
  - Verified 2L-to-FIFO switch (`evtchn_fifo_init_control`, `event_fifo.c:605-641`): allocates `vcb->evtchn_fifo` and `d->evtchn_fifo` (`num_evtchns = 0`) before installing `d->evtchn_port_ops = &evtchn_port_ops_fifo`; concurrent lockless FIFO ops call `evtchn_fifo_word_from_port()` which executes `smp_rmb()` and returns `NULL` while `num_evtchns == 0` until `evtchn_fifo_expand_array` acquires `d->event_lock` after `setup_ports()` completes.
  - Verified `evtchn_port_set_pending` `d->vcpu[vcpu_id]` against early domain setup: `domain_create` requires `max_vcpus >= 1` (`domain.c:822`), and `libxl__build_pre` runs `xc_domain_max_vcpus` (`libxl_dom.c:247`) before `xc_evtchn_alloc_unbound` (`libxl_dom.c:371`) and `xc_domain_set_target` (`libxl_dm.c:2198`).
  - Verified `evtchn_port_is_masked` sole caller `pirq_guest_unmask`: `struct pirq` is RCU-freed (`struct rcu_head` in `xen/include/xen/irq.h:168`), and `pirqs[i]->evtchn` is only `0` or an allocated port whose bucket persists until `evtchn_destroy_final()`.
- Leads produced: none.

## e. Reference counts
- Checked all 13 functions and 4 macros in `event.h:1-309`: none acquire or release `page_info`, `domain`, RCU, or grant-map reference counts.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `evtchn_port_poll` (`event.h:290-307`): only function returning an errno (`-EINVAL`); performs no state mutations and calls `evtchn_read_unlock(evtchn)` on both usable and unusable paths before returning.
- Checked `wait_on_xen_event_channel` (`event.h:188-202`): clears `_VPF_blocked_in_xen` before breaking if the re-evaluated condition is true.
- Checked remaining 12 functions: no multi-step state mutations or partial failure paths.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all 13 functions and 4 macros in `event.h:1-309`: all execute in O(1) time with no loops, no guest-controlled iteration counts, and no continuation state.
- Checked `evtchn_reset` declaration (`event.h:215`): matches preemptible implementation in `event_channel.c:1281-1335`.
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Searched `event.h:1-309`: zero runtime `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls.
- Only check is compile-time `BUILD_BUG_ON(ECS_FREE > ECS_RESERVED)` in `evtchn_usable` (`event.h:183`).
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked all 13 functions and 4 macros in `event.h:1-309`: none write structures or padding to guest memory.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH paths; other vCPUs
- Verified Qubes `r44` build config: `CONFIG_X86_64=y`, `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_EVTCHN_FIFO=y` (default), `CONFIG_PV32` unset, `CONFIG_PV_SHIM` unset, `CONFIG_XSM` unset, `CONFIG_DEBUG` unset.
- Checked `evtchn_port_t` (`uint32_t`): identical width across native 64-bit and 32-bit compat paths (`compat_poll` -> `do_poll` -> `evtchn_port_poll`; `compat_event_channel_op` -> `do_event_channel_op`).
- Checked `arch_evtchn_is_special` (`event.h:178-181`): compiled out because `CONFIG_PV_SHIM` is unset.
- Checked `evtchn_port_is_masked` (`event.h:275-287`): PV-only via `PHYSDEVOP_IRQ_UNMASK_NOTIFY` (`hvm_physdev_op` rejects with `-ENOSYS`).
- Checked cross-vCPU access in `evtchn_port_set_pending` (`event.h:248-254`): `notify_vcpu_id` is an aligned `unsigned short` updated atomically on x86_64 to validated vCPU indices; `d->vcpu[vcpu_id]` is always valid once vCPUs are created.
- Leads produced: none.

## k. XSM checks
- Verified `CONFIG_XSM` is unset in Qubes `r44` (dummy policy in `xen/include/xsm/dummy.h`).
- Checked all 13 functions in `event.h:1-309`: low-level helpers without direct hypercall authorization responsibilities; XSM hooks (`xsm_evtchn_unbound`, `xsm_evtchn_interdomain`, `xsm_evtchn_send`, `xsm_evtchn_status`, `xsm_evtchn_reset`) are enforced by callers in `xen/common/event_channel.c`.
- Checked stub-domain (`XSM_TARGET`) and driver-domain paths into `event.h` (`evtchn_alloc_unbound`, `evtchn_bind_interdomain`, `evtchn_send`, `evtchn_port_is_masked`, `evtchn_port_poll`): no missing privilege gate in `event.h`.
- Leads produced: none.

## l. Chunk XSA history re-check
- Checked all 7 XSAs recorded in `xsa-history.tsv` for `xen/include/xen/event.h`:
  - `XSA-221` (`e7719a0dfac7`): NULL bucket derefs and FIFO `num_evtchns`/`event_array[]` ordering. `port_is_valid` still gates guest port lookups (`_evtchn_from_port`, `evtchn_port_poll`), `evtchn_port_is_masked` receives only 0 or bound PIRQ ports, and `evtchn_fifo_word_from_port` retains both `smp_rmb()` barriers.
  - `XSA-338` (`e59ce972d128`): `port_is_valid` checks only `d->valid_evtchns` (`event.h:148`), not `max_evtchns`.
  - `XSA-340` (`112992b05b2d`): `smp_rmb()` in `port_is_valid` (`event.h:156`) pairs with `smp_wmb()` in `evtchn_allocate_port` (`event_channel.c:240`).
  - `XSA-342` (`e59ce972d128` + `d4bfa0c78f`): `evtchn_usable` (`event.h:173-185`) rejects `xen_consumer != 0` and `state <= ECS_RESERVED`; `evtchn_port_poll` (`event.h:300`) rejects unusable ports with `-EINVAL`.
  - `XSA-343` (`e045199c7c` + `5f2df45ead`): `evtchn_usable` and per-channel `rwlock_t` (`evtchn_read_lock`/`evtchn_read_trylock`/`evtchn_read_unlock`) prevent `evtchn_reset()` ABI-switch races across every port-op wrapper in `event.h:242-307`.
  - `XSA-344` (`2785b2a9e04a`): `evtchn_reset` declaration (`event.h:215`) includes `bool resuming`.
  - `XSA-453` (`197ecd838a2a`): `evtchn_read_lock` (`event.h:121`) and `evtchn_read_trylock` (`event.h:126`) remain `static always_inline`; DWARF (`meta/r44/build/dwarf-functions.tsv`) confirms all 13 functions are inlined across every compilation unit.
- Leads produced: none.
