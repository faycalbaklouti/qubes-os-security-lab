# Bug-Class Audit Checklist: X44-0016 (`xen/common/domain.c:1-1477`, r44)

Scope checked: `xen/common/domain.c:1-1477` (43 functions, all compiled under Qubes r44 `xen/.config`).

## Note on `scope.tsv` reachability

`scope.tsv` classifies `xen/common/domain.c` as class `G` with the note: "hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers". That description mostly describes the second half of `xen/common/domain.c` (`X44-0017`, `common_vcpu_op`, guest area mapping) and other files in the priority group (`G01`). In lines 1-1477 (`X44-0016`):
- Directly guest-reachable functions (via `memory_op`, `dm_op`, `domctl`, `sched_op`, `evtchn_op`, `grant_table_op`, `hvm_op`, `physdev_op`, `ioreq_send` / `vcpu_ioreq_handle_completion`, or `domain_crash`): `domid_to_domain`, `get_domain_by_id`, `rcu_lock_domain_by_id`, `knownalive_domain_from_domid`, `rcu_lock_domain_by_any_id`, `rcu_lock_remote_domain_by_id`, `rcu_lock_live_remote_domain_by_id`, `domain_changed_state`, `set_domain_state_info`, `get_domain_state`, `__domain_finalise_shutdown`, `vcpu_check_shutdown`, `__domain_crash`, `domain_shutdown`, `vcpu_start_shutdown_deferral`, `vcpu_end_shutdown_deferral`, plus teardown/cleanup functions operating on untrusted guest state (`domlist_remove`, `free_domain_struct`, `free_vcpu_struct`, `vmtrace_free_buffer`, `vcpu_destroy`, `domain_teardown`, `_domain_destroy`, `domain_kill`).
- Boot-only / dom0-only functions (`XSM_PRIV` or `__init` or VIRQ_DOM_EXC global handler): `domlist_insert`, `domain_init_states`, `domain_deinit_states`, `vcpu_info_reset`, `alloc_domain_struct`, `alloc_vcpu_struct`, `vmtrace_alloc_buffer`, `vcpu_teardown`, `vcpu_create`, `late_hwdom_init` (also compiles to `return 0` because `CONFIG_LATE_HWDOM` is off), `parse_extra_guest_irqs`, `parse_dom0_param`, `domain_pending_scrub_free`, `get_unique_id`, `sanitise_domain_config`, `domain_create`, `setup_system_domains`, `domain_set_node_affinity`, `domain_resume`.

## Per-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `DOMAIN_HASH(_id)` (`domain.c:65`) in `domlist_insert` (`87`), `domlist_remove` (`112`), and `domid_to_domain` (`1216`): `((int)(_id) & (DOMAIN_HASH_SIZE - 1))` masks any 16-bit `domid_t` unconditionally to `0..255` (`domain_hash[256]`).
- Checked `dom_state_changed` bitmap sizing and indexing in `domain_init_states` (`154-162`), `domain_changed_state` (`185`), and `get_domain_state` (`242-248`): `BITS_TO_LONGS(DOMID_FIRST_RESERVED)` allocates `BITS_TO_LONGS(0x7FF0) = 512` `unsigned long`s = `32768 = DOMID_MASK + 1` bits. `find_next_bit(dom_state_changed, DOMID_MASK + 1, dom + 1)` with `unsigned int dom = -1` starts at `dom + 1 == 0` on the first iteration and breaks once `dom >= DOMID_FIRST_RESERVED` (`0x7FF0`); `d->domain_id` for non-system domains is always `< DOMID_FIRST_RESERVED`.
- Checked `vcpu_info_reset` (`319-321`): bounds `v->vcpu_id < XEN_LEGACY_MAX_VCPUS` before indexing `shared_info(d, vcpu_info[])`.
- Checked `vmtrace_alloc_buffer` / `vmtrace_free_buffer` (`377, 400`): loop bound `d->vmtrace_size >> PAGE_SHIFT` is power-of-two page-aligned by `arch_sanitise_domain_config` (dom0-only, 0 under Qubes defaults).
- Checked `vcpu_create` (`468-473, 511-520`): bounds `vcpu_id < d->max_vcpus`, checks monotonic packing for non-idle domains, `int prev_id = v->vcpu_id - 1` cannot overflow since `max_vcpus <= MAX_VIRT_CPUS`.
- Checked `sanitise_domain_config` (`798-872`): validates `max_vcpus >= 1` and flags (dom0-only).
- Checked `domain_shutdown` (`1381-1426`): `u8 reason` is stored into `unsigned int d->shutdown_code` (`0..255`), shifted by `XEN_DOMINF_shutdownshift` (`16`) in `domctl.c:92` without overflowing 32-bit `info->flags`.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array index and bitmap operation in `domain.c:1-1477`:
  - `domain_hash[DOMAIN_HASH(dom)]` (`1216`): `DOMAIN_HASH` uses a bitwise `& 255` mask on `domain_hash[256]`, which bounds the index arithmetically even under speculation (no conditional branch to mispredict).
  - `dom_state_changed` bitops (`162, 185, 242, 248`): indexed by kernel-assigned `d->domain_id` or bitmap scan result; dom0-only for the scan.
  - `shared_info(d, vcpu_info[v->vcpu_id])` (`320`) and `d->vcpu[vcpu_id]` (`468, 511, 515`): kernel-internal `v->vcpu_id` / dom0-only paths.
  - `pg[i]` (`379, 401, 424`): kernel-only `vmtrace_size`.
- Leads produced: none.

### c. Guest memory reads/writes, double fetches, unchecked handles
- Checked lines 1-1477 for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_*`: none appear in `X44-0016`. All guest structures (`xen_domctl`, `xen_mem_access_op`, `xen_dm_op`, `xen_mem_acquire_resource`, `sched_shutdown`) are copied into local kernel structs by callers (`domctl.c`, `mem_access.c`, `dm.c`, `memory.c`, `sched/core.c`) before invoking functions in this chunk.
- Leads produced: none.

### d. Locking, lock order, RCU, teardown races, use-after-free
- Checked `domlist_update_lock` and `domlist_read_lock` in `domlist_insert` (`77-91`), `domlist_remove` (`104-118`), `domid_to_domain` (`1212-1225`), `get_domain_by_id` (`1231-1237`), `rcu_lock_domain_by_id` (`1247-1253`), `knownalive_domain_from_domid` (`1262-1266`): all list/hash mutations use `rcu_assign_pointer` under `domlist_update_lock`; all lookups hold `rcu_read_lock(&domlist_read_lock)` with `rcu_dereference`; `rcu_lock_domain_by_id` acquires per-domain `rcu_lock_domain(d)` before releasing `domlist_read_lock`.
- Checked `lock_dom_exc_handler()` / `unlock_dom_exc_handler()` vs `d->shutdown_lock` in `domain_changed_state` (`176-188`), `get_domain_state` (`228-270`), and `__domain_finalise_shutdown` (`275-294`): `__domain_finalise_shutdown` holds `d->shutdown_lock` while calling `domain_changed_state(d)` -> `read_lock(&hdl->event_lock)` and `evtchn_send()` -> `evtchn_read_lock`. Verified across `xen/common/event_channel.c` that no path holding `event_lock` or an evtchn lock acquires `shutdown_lock` or invokes `domain_crash`/`domain_shutdown`.
- Checked `d->shutdown_lock` and Dekker `smp_mb()` pairing across `domain_shutdown` (`1390-1423`), `vcpu_check_shutdown` (`296-312`), `vcpu_start_shutdown_deferral` (`1458-1469`), `vcpu_end_shutdown_deferral` (`1471-1477`), and `domain_resume` (`1428-1456`): `domain_shutdown` sets `is_shutting_down = 1`, executes `smp_mb()`, then reads `v->defer_shutdown`; `vcpu_start_shutdown_deferral` / `vcpu_end_shutdown_deferral` write `v->defer_shutdown`, execute `smp_mb()`, then read `d->is_shutting_down` and take `d->shutdown_lock` via `vcpu_check_shutdown(v)`. `domain_resume` pauses the entire domain before acquiring `shutdown_lock`.
- Checked `d->page_alloc_lock` in `domain_pending_scrub_free` (`638-645`) against `stash_allocation` / `get_stashed_allocation` (`xen/common/memory.c:170-227`): all accesses hold `d->page_alloc_lock`, and `stash_allocation` checks `d->is_dying` under that lock; `domain_teardown` runs after `d->is_dying = DOMDYING_dying` (or `DOMDYING_dead` on `domain_create` failure).
- Checked `domain_kill` (`1307-1356`): serialized by `domctl_lock`; calls `domain_pause(d)`, sets `d->is_dying = DOMDYING_dying`, executes `rspin_barrier(&d->domain_lock)`, calls `vnuma_replace(d, NULL)` (XSA-502 fix, takes `write_lock(&d->vnuma_rwlock)`), `domain_set_outstanding_pages(d, 0)` (takes `page_alloc_lock` + `heap_lock`), and runs `unmap_guest_area` with domain paused before setting `DOMDYING_dead` and calling `put_domain(d)`.
- Checked `late_hwdom_init` (`571-577`): acquires `write_lock(&dom0->caps_lock)` (XSA-492); `CONFIG_LATE_HWDOM` is disabled in Qubes.
- Leads produced: none.

### e. Reference counts and error-path leaks/underflows
- Checked `get_domain_by_id` (`1234`), `rcu_lock_domain_by_id` (`1250`), `rcu_lock_domain_by_any_id` (`1273-1275`), `rcu_lock_remote_domain_by_id` (`1280-1287`), `rcu_lock_live_remote_domain_by_id` (`1295-1302`): every error path releases the acquired RCU lock (`rcu_unlock_domain(*d)`) when `*d == current->domain` or `(*d)->is_dying`. Verified all callers (`dm.c`, `p2m.c`, `memory.c`, `mem_access.c`, `cpupool.c`) check non-zero return before dereferencing or unlocking `*d`.
- Checked `vmtrace_alloc_buffer` (`385-432`) and `vmtrace_free_buffer` (`365-383`): `refcnt_err` unwinds pages `0..i-1` with `put_page_alloc_ref` + `put_page_and_type` and leaves `v->vmtrace.pg == NULL`.
- Checked `domain_create` (`874-1124`) early failure paths (`884`, `887`, `922-923`): returns `ERR_PTR(...)` without calling `_domain_destroy(d)` or `domid_free(domid)`. Because `domctl.c:676` allocates `domid` via `domid_alloc()` and commit `656b9ca03bd3` removed `domid_free(domid)` from `domctl.c`, those early returns in `domain_create` leak a bit in `domid_bitmap` (dom0-only; not reachable by untrusted guests, noted as a dom0-only observation).
- Checked `domain_kill` (`1348`): calls `put_domain(d)` exactly once upon transitioning `DOMDYING_dying -> DOMDYING_dead`.
- Checked `get_domain_state` (`246-261`): unlocks `d` on both continue (`251`) and success (`260`) paths, and unlocks `hdl` on `out:` (`270`).
- Leads produced: none (dom0-only `domid` leak in `domain_create` early exits is outside the guest threat model).

### f. Error paths leaving state half-updated
- Checked `vcpu_create` (`457-540`): `d->vcpu[vcpu_id]` and `next_in_list` are linked only after all fallible steps (`alloc_vcpu_struct`, `vmtrace_alloc_buffer`, `sched_init_vcpu`, `arch_vcpu_create`); `fail_sched` destroys sched, waitqueue, vcpu_teardown, and vcpu_struct.
- Checked `domain_create` (`874-1124`): `domlist_insert(d)` is last after all fallible init steps; `fail:` restores `hardware_domain` / `old_hwdom->cdf`, sets `DOMDYING_dead` and `DOMAIN_DESTROYED`, tears down `sched`, `vcpu`, `arch`, `gnttab`, `evtchn` + `pirq_tree`, `watchdog`, calls `domain_teardown(d)` and `_domain_destroy(d)`.
- Checked `domain_set_node_affinity` (`1182-1209`): rejects empty intersection before taking lock or modifying state.
- Leads produced: none.

### g. Hypercall continuations and preemption
- Checked `domain_teardown` (`658-742`): uses Duff's-device `PROGRESS`/`PROGRESS_VCPU` state machine stored in kernel-only `d->teardown.{val,vcpu}`; `gnttab_release_mappings` (XSA-380) and `arch_domain_teardown` propagate `-ERESTART`; `vcpu_teardown` only frees vmtrace buffer (unused in Qubes).
- Checked `domain_kill` (`1307-1356`): checks `rc` after `domain_teardown`, `evtchn_destroy` (XSA-344), `domain_relinquish_resources`, and `cpupool_move_domain` (`return -ERESTART`), preserving `d->is_dying == DOMDYING_dying` across continuations.
- Checked `get_domain_state` (`240-267`): scans at most 32752 bits (`DOMID_FIRST_RESERVED`) of `dom_state_changed` and is restricted to the `VIRQ_DOM_EXC` handler (dom0).
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Inspected all 23 `ASSERT`/`BUG`/`BUG_ON`/`panic`/`BUILD_BUG_ON` sites in lines 1-1477:
  - `ASSERT(!dom_state_changed)` (`151`), `ASSERT(rw_is_write_locked_by_me(...))` (`152, 171`): dom0-only `VIRQ_DOM_EXC` bind/close, invariant holds.
  - `BUG_ON(!spin_is_locked(&d->shutdown_lock))` (`279`): both callers (`vcpu_check_shutdown`, `domain_shutdown`) acquire `d->shutdown_lock` immediately before.
  - `BUILD_BUG_ON` (`332, 352, 705`): compile-time only.
  - `ASSERT_UNREACHABLE` (`471, 535, 1119`), `BUG_ON(prev_id < 0)` (`517`), `ASSERT(dom0 != NULL)` (`558`), `ASSERT(!d->pending_scrub)` (`753`), `ASSERT(...)` (`894, 902, 1019, 1083`), `panic(...)` (`917, 1137, 1169, 1178`): all boot/dom0-only or guaranteed by prior checks (`err = err ?: -EILSEQ` at `1084` provides release-build safety).
  - `BUG_ON(!d->is_dying)` (`663, 751`), `BUG()` (`738`), `BUG_ON(atomic_read(&d->refcnt) != DOMAIN_DESTROYED)` (`752`): invariants strictly maintained by `domain_kill`, `domain_destroy`, and `domain_create` error path; not reachable with violated state by guests.
  - `__domain_crash` (`1359`): only crashes the specified domain `d` (never the host unless `d` is `hardware_domain`).
- Leads produced: none.

### i. Uninitialized data copied to a guest
- Checked `set_domain_state_info` (`190-209`) and `get_domain_state` (`211-273`): `struct xen_domctl_get_domain_state` (`public/domctl.h:1268-1280`) consists of `uint16_t state; uint16_t caps; uint32_t pad0; uint64_t unique_id;` (16 bytes, zero implicit compiler padding). `pad0` is verified 0 on entry (`218`), `state`/`caps`/`unique_id` are all explicitly assigned (`193-208`) or zeroed via `memset(info, 0, sizeof(*info))` (`263`), and the outer `struct xen_domctl curop` was populated via `copy_from_guest` in `do_domctl` before copyback.
- Leads produced: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs' state
- No compat translation functions exist in lines 1-1477 (`CONFIG_PV32` is disabled in Qubes, while `CONFIG_COMPAT=y` for 32-bit HVM guests).
- Verified `dm_op` (`xen/arch/x86/hvm/dm.c:355-365`) and `mem_access_memop` (`xen/common/mem_access.c:42-52`) are exposed in `xen/include/hypercall-defs.c` to PV64 (stub domains), HVM64 (HVM/PVH qubes), and HVM32 (`compat_dm_op` / `compat_memory_op`), and both invoke `rcu_lock_remote_domain_by_id` / `rcu_lock_live_remote_domain_by_id` before XSM checks.
- Checked multi-vCPU state transitions in `domain_shutdown`, `vcpu_check_shutdown`, `vcpu_start_shutdown_deferral`, and `vcpu_end_shutdown_deferral`: cross-vCPU visibility is guarded by `d->shutdown_lock` and `smp_mb()`.
- Leads produced: `X44-0016-01`, `X44-0016-02`.

### k. XSM checks and pre-XSM information disclosure
- Audited every `xsm_*` call in `domain.c:1-1477` and every caller's XSM ordering relative to `domain.c`'s lookup helpers:
  - `get_domain_state` (`247`): `xsm_get_domain_state(XSM_XS_PRIV, d)` is checked in `do_domctl` (`domctl.c:392`) and again per-domain inside the `dom_xen` loop (`domain.c:247`). Under dummy XSM (`XSM_XS_PRIV` falls through to `XSM_DM_PRIV`), a stub domain can query `get_domain_state` only for its own target domain (`d != dom_xen`), never for `dom_xen` (`current->domain != hdl` -> `-EACCES`).
  - `rcu_lock_remote_domain_by_id` (`1278-1290`): returns `-ESRCH` when `dom` does not exist and `-EPERM` when `dom == current->domain->domain_id`. Its guest-reachable callers (`dm_op` at `arch/x86/hvm/dm.c:355`, `acquire_resource` at `common/memory.c:1433`, `p2m_add_foreign` at `arch/x86/mm/p2m.c:1919`) perform their XSM check (`xsm_dm_op`, `xsm_domain_resource_map`, `xsm_map_gmfn_foreign`) *after* `rcu_lock_remote_domain_by_id` (and in `dm_op`, `is_hvm_domain(d)` returning `-EINVAL` also runs before `xsm_dm_op`). Consequently, any unprivileged HVM, PVH, or PV64 guest can enumerate all active foreign domain IDs (`-ESRCH` vs `-EPERM`/`-EINVAL`) and classify each existing foreign domain as PV vs HVM/PVH (`-EINVAL` vs `-EPERM`). Upstream recently fixed the exact same cross-domain existence oracle in `do_domctl` (commit `a89ca7890165`, June 2026), but left `rcu_lock_remote_domain_by_id` and its callers unfixed. -> **Lead `X44-0016-01`**.
  - `rcu_lock_live_remote_domain_by_id` (`1292-1305`): calls `rcu_lock_remote_domain_by_id` and then checks `(*d)->is_dying`, returning `-EINVAL` before the caller's XSM check (`mem_access_memop` at `common/mem_access.c:42-52`, where `p2m_mem_access_sanity_check(d)` also runs before `xsm_mem_access(XSM_DM_PRIV, d)`). Because `XENMEM_access_op` is built (`CONFIG_VM_EVENT=y`) and dispatched to all PV64, HVM64, and HVM32 guests without gating on `vm_event` rings beforehand, any unprivileged guest can additionally distinguish live vs dying foreign HVM/PVH domains (`-EPERM` vs `-EINVAL`) and detect when a foreign domain enters teardown on Intel VMX hosts. -> **Lead `X44-0016-02`**.
- Leads produced: `X44-0016-01`, `X44-0016-02`.

### l. Chunk's XSA history review
Checked all 15 XSAs listed in `xsa-history.tsv` for `xen/common/domain.c`:
- `XSA-9` (`8e66050e3223`, `domain_create` error codes): checked `domain_create` `fail:` path (`1083-1084`); release-build fallback `err = err ?: -EILSEQ` prevents returning 0 on failure.
- `XSA-20` (`dfa0cb6a14b3`), `XSA-45` (`4939f9a6dee4`), `XSA-60` (`62652c00efa5`), `XSA-77/97` (`95e6d8222468`), `XSA-275`, `XSA-296` (`0bf9f8d3e399`), `XSA-327` (`3fdc211b01b2`), `XSA-552`: touched functions in the second half of `domain.c` (`X44-0017`, e.g., `vcpu_reset`, `VCPUOP_register_vcpu_info`, `hypercall_create_continuation`) or arch/iommu code; verified no recurrence in lines 1-1477.
- `XSA-149` (`d46896ebbb23`, leaking `d->vcpu`): verified `XFREE(d->vcpu)` runs in `domain_create` `fail:` (`1100`) and `complete_domain_destroy` (`X44-0017`). Checked all other `domain_create` allocations (`d->console`, `d->dirty_cpumask`, `d->rangesets`, `d->pirq_tree`, `d->iomem_caps`/`irq_caps`, `d->vcpu`) against `fail:` and `_domain_destroy`; all heap allocations are freed. (Only the dom0-only `domid_bitmap` bit on `domain_create` early exits `884/887/923` is missed.)
- `XSA-302` (`319f9a0ba94c`, PCI quarantine `dom_io`): `dom_io` created in `setup_system_domains` (`1167`).
- `XSA-344` (`8fe7b5f9960f`, `evtchn_destroy` preemption): verified `domain_kill` (`1330-1332`) checks `rc` and breaks to propagate `-ERESTART`.
- `XSA-380` (`b1ee10be5625`, `gnttab_release_mappings` preemption): verified `domain_teardown` (`711-714`) preserves progress via `PROGRESS(gnttab_mappings)` and propagates `-ERESTART`; checked whether any other teardown step in `domain_kill` or `domain_teardown` can perform unbounded guest-controlled work without preemption: `domain_llc_coloring_free` (off), `domain_pending_scrub_free` (single stashed allocation), `vcpu_teardown` (vmtrace_size=0 in Qubes, bounded by `max_vcpus`), `argo_destroy` (off), `vnuma_replace` (dom0-configured vnuma), `unmap_guest_area` (bounded by `max_vcpus`).
- `XSA-492` (`960713dfd4a4`, `caps_lock`): verified `rwlock_init(&d->caps_lock)` at `domain.c:945` and `write_lock(&dom0->caps_lock)` in `late_hwdom_init` (`571-577`, disabled under Qubes).
- `XSA-502` (`2afa6fea9d9e`, `vnuma_replace` teardown race): verified `domain_kill` (`1323`) uses `vnuma_replace(d, NULL)`; checked adjacent teardown steps in `domain_kill` (`argo_destroy`, `domain_set_outstanding_pages`, `unmap_guest_area`, `vm_event_cleanup`) for similar unlocked races with concurrent hypercalls (all properly synchronized under their respective locks or after `domain_pause(d)`).
- Leads produced: none (existing XSA fixes in lines 1-1477 are complete).
