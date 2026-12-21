# Bug-Class Checklist — X44-0102 (`xen/common/event_channel.c:1-1353`)

Note: Scope check against `scope.tsv` (`class G: event channel hypercalls and the 2-level and FIFO ABIs, used by every qube`) matches the code; `set_global_virq_handler` (`:1013-1074`) is dom0-only via `XEN_DOMCTL_set_virq_handler` (`common/domctl.c:896`), and `old_state` (`:59-66`) is uncompiled under `!CONFIG_DEBUG`.

## a. Sizes, counts, and indices from a guest
- Checked `evtchn_allocate_port` (`:202`, `:241`), `get_free_port` (`:258`), `evtchn_get_port` (`:307-312`), `evtchn_bind_virq` (`:480-498`), `evtchn_bind_ipi` (`:566-569`), `evtchn_bind_pirq` (`:634-637`), `evtchn_close` (`:707`), `evtchn_send` (`:849`, `:851`), `evtchn_status` (`:1128`, `:1136`), `evtchn_bind_vcpu` (`:1198-1203`), `evtchn_unmask` (`:1254`), and `evtchn_set_priority` (`:1340`).
- Verified `d->max_evtchn_port` is clamped to `INT_MAX` (`:1629`), `max_evtchns(d)` caps ports at 4096 (2L 64-bit), 1024 (2L 32-bit), or 131072 (FIFO), `virq_to_evtchn[]` and `pirq->evtchn` / `next_port` / `prev_port` use `evtchn_port_t` (32-bit), and negative errno values cast to `evtchn_port_t` fail `port_is_valid()`.
- Leads: none.

## b. Speculative bounds hardening (`array_index_nospec` / `evaluate_nospec`)
- Checked all guest-indexed lookups: `_evtchn_from_port` (`:154`) -> `evtchn_from_port` (`xen/include/xen/event.h:161-167`, uses `array_index_nospec` for bucket 0 and `array_access_nospec` for `d->evtchn_group`); `evtchn_bind_virq` (`:491`, applies `array_index_nospec` before `get_virq_type`, `get_global_virq_handler`, and `v->virq_to_evtchn[virq]`); `domain_vcpu` (`xen/include/xen/sched.h:1094`, applies `array_index_nospec` for `evtchn_bind_virq`, `evtchn_bind_ipi`, `evtchn_bind_vcpu`); `evtchn_bind_pirq` (`:636-660`, radix-tree lookup masks each level with `RADIX_TREE_MAP_MASK` in `radix-tree.c:218`).
- Leads: none.

## c. Guest memory access and double fetches
- Checked callers in `do_event_channel_op` (`:1355-1514`) and `do_event_channel_op_compat` (`xen/arch/x86/compat.c:53-79`): every operation copies its fixed-size argument struct once into a stack local via `copy_from_guest` before passing pointers into `event_channel.c:1-1353`; no function in lines 1-1353 touches guest memory directly.
- Leads: none.

## d. Locking, RCU, and teardown races
- Checked lock ordering (`d->event_lock` in pointer order `d1 < d2`, then `evtchn->lock` via `double_evtchn_lock` address order `:369-373`, then `v->virq_lock` or `irq_desc->lock`), `evtchn_close` interdomain retry with `rcu_lock_domain(d2)` and state re-validation (`:780-824`), `evtchn_send` RCU domain ref around `evtchn_read_unlock` for Xen callbacks (`:875-886`), `evtchn_bind_pirq` lockless `pirq_access_permitted` radix-tree lookup (`:639`, RCU-freed nodes and `struct pirq`), `evtchn_reset` FIFO teardown under `write_lock(&d->event_lock)` once `active_evtchns == xen_evtchns` (`:1319-1332`), and `evtchn_alloc_unbound` / `evtchn_bind_interdomain` / `evtchn_status` acquiring foreign `d->event_lock` before authorization (`:330`, `:399-411`, `:1143`).
- Leads: `X44-0102-01`, `X44-0102-02`, `X44-0102-03`.

## e. Reference counts
- Checked `rcu_lock_domain_by_any_id` / `rcu_unlock_domain` pairings in `evtchn_alloc_unbound` (`:326`, `:359`), `evtchn_bind_interdomain` (`:395`, `:469`), `evtchn_status` (`:1132`, `:1139`, `:1184`); `rcu_lock_domain` / `rcu_unlock_domain` in `evtchn_close` (`:786`, `:839`) and `evtchn_send` (`:881`, `:884`); `get_domain` / `put_domain` in `set_global_virq_handler` (`:1027`, `:1071`, dom0-only leak when `d == hardware_domain` and slot is NULL), `clear_global_virq_handlers` (`:1096`), and `lock_dom_exc_handler` / `unlock_dom_exc_handler` (`:1106`, `:1121`).
- Leads: none (dom0-only leak in `set_global_virq_handler` is outside the guest threat model).

## f. Error paths leaving half-updated state
- Checked `alloc_evtchn_bucket` (`:186-188`), `evtchn_allocate_port` (`:221-243`, group reuse on bucket OOM, freed in `evtchn_destroy_final`), `evtchn_alloc_unbound` (`:332-357`, `check_free_port` reverts `active_evtchns` but leaves any newly allocated bucket/group on foreign `d` after `xsm_evtchn_unbound` fails), `evtchn_bind_interdomain` (`:411-464`), `evtchn_bind_virq` (`:515-529`, XSA-496 fix guards `domain_deinit_states`), `evtchn_bind_pirq` (`:651-694`, clears `info->evtchn` and calls `pirq_cleanup_check` + `check_free_port`).
- Leads: `X44-0102-01`.

## g. Hypercall continuations and preemption
- Checked `evtchn_reset` (`:1281-1335`) and `do_event_channel_op` (`:1458-1479`): preemption runs every 64 ports (`!(i & 0x3f) && hypercall_preempt_check()`); `d->next_evtchn = i` (`:1313`) re-checks closed port `i` on resume and direct guest `EVTCHNOP_reset_cont` can bypass `-EBUSY` only on the caller's own domain (no cross-domain or Xen memory corruption). Checked unbounded linear port scan in `get_free_port` (`:258`, up to `d->max_evtchn_port`) held under foreign `write_lock(event_lock)` in `evtchn_alloc_unbound` and `evtchn_bind_interdomain`.
- Leads: `X44-0102-01`, `X44-0102-02`.

## h. Debug-only `ASSERT()` and reachable `BUG()` / `BUG_ON()`
- Checked every `ASSERT` and `BUG`/`BUG_ON` under `!CONFIG_DEBUG`: `evtchn_write_unlock` (`:71`, callers uphold `ECS_FREE`/`ECS_UNBOUND` invariant), `get_xen_consumer` (`:116`, `BUG_ON`, <=3 fixed in-tree callbacks < `NR_XEN_CONSUMERS=7`), `get_virq_type` (`:147`, guarded by callers), `double_evtchn_lock` (`:367`, `lchn != rchn` guaranteed because `ECS_FREE != ECS_UNBOUND` at bind and peer != self at close), `evtchn_close` (`:770`, `:811-813`, `:827`, invariants upheld under dual `event_lock`), `send_guest_*` (`:924`, `:951`, `:991` `BUG_ON(!is_hvm_domain(d))` guarded by `pirq_guest_unbind` synchronization on PV and `is_hvm_domain` check in `physdev.c:219`), `send_global_virq` (`:1008`), `evtchn_status` (`:1177`).
- Leads: none.

## i. Uninitialized data copied to guest
- Checked `evtchn_alloc_unbound`, `evtchn_bind_interdomain`, `evtchn_bind_virq`, `evtchn_bind_ipi`, `evtchn_bind_pirq`, and `evtchn_status` with `do_event_channel_op` (`:1366-1506`): all structs are populated from guest memory via `copy_from_guest` before writing output fields and calling `__copy_to_guest`, preventing Xen stack disclosure through padding or inactive union members.
- Leads: none.

## j. 32-bit compat and PV / HVM / PVH path differences
- Checked `hypercall-defs.c:248,269` and `xen/arch/x86/compat.c:53-79`: public `evtchn_*` structs are 32/64-bit layout-compatible; `do_event_channel_op_compat` dispatches legacy PV64 calls directly to `do_event_channel_op`. Checked PV vs HVM vs PVH in `evtchn_bind_pirq` (`:639`, `:669`), `evtchn_close` (`:739-752`), and `send_guest_pirq` (`:991`); noted PVH (`is_hvm_domain && !has_pirq`) can still call `evtchn_bind_pirq` in `r44`/`r43` (hardened upstream in `e4956d5e6b`), but without mapped physical IRQs (`domain_pirq_to_irq <= 0` on IOAPIC systems) it only creates cleanable dummy `struct pirq` entries.
- Leads: none.

## k. XSM checks (including stubdom and driver domains)
- Checked every `xsm_evtchn_*` hook in `event_channel.c:1-1353` against `xen/include/xsm/dummy.h:297-336` (`CONFIG_XSM` off): `xsm_evtchn_unbound` (`:341`, `XSM_TARGET`, called too late after foreign `write_lock` + `evtchn_get_port`), `xsm_evtchn_interdomain` (`:438`, `XSM_HOOK`, remote `rchn` check occurs after foreign `write_lock` + `evtchn_get_port(ld)`), `xsm_evtchn_send` (`:865`, `XSM_HOOK`), `xsm_evtchn_status` (`:1145`, `XSM_TARGET`, called too late after `_evtchn_from_port` + foreign `read_lock`), `xsm_evtchn_reset` (`:1470`, `XSM_TARGET`, checked before `evtchn_reset`). Verified stubdom (`XSM_DM_PRIV` -> passes `XSM_TARGET` on its target HVM) only reaches its own target domain and `evtchn_reset` additionally requires `controller_pause_count`.
- Leads: `X44-0102-01`, `X44-0102-02`, `X44-0102-03`.

## l. Historical XSA review
- Reviewed all 9 XSAs from `xsa-history.tsv`: XSA-46 (`545607eb3c`, IRQ/PIRQ fixes), XSA-47 (`99b9ab0b3e`, deferred bucket pointer store on XSM failure — note `evtchn_alloc_unbound` still allocates buckets on foreign domains prior to `xsm_evtchn_unbound`), XSA-221 (`e7719a0dfa`, NULL derefs on port lookup), XSA-340 (`112992b05b`, `smp_wmb`/`smp_rmb` around `valid_evtchns`), XSA-342/343 (`62bcdc4edb`, 32-bit 2L limit + FIFO/locking hardening), XSA-344 (`8fe7b5f996`, `evtchn_destroy` preemption), XSA-453 (`197ecd838a`, `always_inline` lock wrappers), XSA-496 (`40c59b6c29`, `evtchn_bind_virq` conditional `domain_deinit_states` present at `:526-527`).
- Leads: `X44-0102-01`.
