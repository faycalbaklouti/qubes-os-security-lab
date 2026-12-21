# Bug-Class Checklist: X43-0010 (`xen/common/domain.c:1-1470`, tree `r43`)

Chunk scope: 47 functions (`__domain_finalise_shutdown` through `domain_unpause_except_self`), lines 1-1470 of `/srv/lanes/xenwave/trees/r43/xen/common/domain.c`.

Note on `scope.tsv`: Class `G` matches the code, but the `scope.tsv` reachability note ("...the domctl subset a stub domain may use on its target (XSM_DM_PRIV)...") understates reachability in `r43`. Any unprivileged HVM, PVH, stub, or driver domain (not only a stub domain holding `XSM_DM_PRIV`) reaches `rcu_lock_domain_by_id()` via `do_domctl()` (`xen/common/domctl.c:370`), `get_domain_by_id()` via `do_domctl(XEN_DOMCTL_set_target)` (`xen/common/domctl.c:513`), `rcu_lock_remote_domain_by_id()` via `do_dm_op()` (`xen/arch/x86/hvm/dm.c:354`) and `acquire_resource()` (`xen/common/memory.c:1279`), `rcu_lock_live_remote_domain_by_id()` via `mem_access_memop()` (`xen/common/mem_access.c:42`), `rcu_lock_domain_by_any_id()` via `memory_op`/`grant_table_op`/`event_channel_op`/`hvm_op`, `vcpu_start_shutdown_deferral()` / `vcpu_end_shutdown_deferral()` via `ioreq` emulation, `domain_shutdown()` / `__domain_crash()` via `sched_op` and guest traps, `vcpu_pause()` / `vcpu_unpause()` via `vlapic_init_sipi_one()`, and `domain_pause_nosync()` / `domain_unpause()` via `hvm_shadow_handle_cd()`.

## a. Sizes, counts, and indices from a guest
- Checked `DOMAIN_HASH(_id)` (`xen/common/domain.c:61-62`, used at `776`, `778`, `916`, `1260`): `domid_t` (`uint16_t`) is masked with `&(DOMAIN_HASH_SIZE - 1)` (`& 255`), constraining the index into `domain_hash[256]` to `0..255`.
- Checked `vcpu_info_reset()` (`126-134`): `v->vcpu_id < XEN_LEGACY_MAX_VCPUS` (`131`) bounds indexing of `shared_info(d, vcpu_info[])`; `v->vcpu_id` is Xen-assigned and callers are dom0/PV-shim only.
- Checked `vmtrace_free_buffer()` (`136-152`) and `vmtrace_alloc_buffer()` (`154-197`): `d->vmtrace_size >> PAGE_SHIFT` is validated at `xen/arch/x86/domain.c:706` (power of 2 in `[PAGE_SIZE, 64M]`) and set only from dom0 `XEN_DOMCTL_createdomain`.
- Checked `vcpu_create()` (`233-238`, `276-285`) and `domain_create()` (`678`, `701-706`): `vcpu_id >= d->max_vcpus` and sequential packing checks; `d->vcpu` sized via `xzalloc_array(struct vcpu *, config->max_vcpus)` from dom0 config; `d->nr_pirqs` capped by `min(d->nr_pirqs, nr_irqs)`.
- Checked `domain_shutdown()` (`1080-1125`): `reason` is `u8` (`0..255`) while `SHUTDOWN_CODE_INVALID` is `~0u` (`xen/include/xen/sched.h:538`), so guest-supplied `reason` cannot collide with the sentinel.
- Checked `vcpu_pause_by_systemcontroller()` (`1289-1307`), `vcpu_unpause_by_systemcontroller()` (`1309-1327`), `_domain_pause_by_systemcontroller()` (`1367-1389`), and `domain_unpause_by_systemcontroller()` (`1401-1436`): `cmpxchg` loops cap `controller_pause_count` at `255` (`-EOVERFLOW`) and guard against `< 0` (`-EINVAL`).
- Checked `complete_domain_destroy()` (`1190`, `1221`): loop index `int i = d->max_vcpus - 1; i >= 0; i--`; `d->max_vcpus` is bounded well below `INT_MAX` by `arch_sanitise_domain_config()`.
- Checked `get_domain()` (`xen/include/xen/sched.h:687-699`, called at `xen/common/domain.c:934`): `int old` increments by 1 without checking `old == 0` or `old == INT_MAX` (only `old & DOMAIN_DESTROYED`).
- Leads produced: `X43-0010R-01` (resurrection of `refcnt == 0` in `get_domain_by_id()`).

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `domid_to_domain()` (`912-925`): `domain_hash[DOMAIN_HASH(dom)]` uses a bitwise mask (`& 255`), so index range `0..255` holds even under speculative execution without a branch.
- Checked `if ( d->domain_id == dom )` (`920`), `rcu_lock_domain_by_any_id()` (`973`), and `rcu_lock_remote_domain_by_id()` (`983`): no `evaluate_nospec()`, but callers already control `dom` and downstream XSM checks in `xen/include/xsm/dummy.h:85,90,94` apply `evaluate_nospec()`.
- Checked `d->vcpu[vcpu_id]` (`233`, `276`, `1192`, `1222`) and `shared_info(d, vcpu_info[v->vcpu_id])` (`132`): indices are Xen-assigned `vcpu_id`s in dom0/teardown paths, not guest-controlled.
- Leads produced: none.

## c. Guest memory double fetches and `copy_*_guest` / `guest_handle_okay`
- Checked lines `1-1470` of `xen/common/domain.c`: no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls appear in this chunk (guest copy paths in `domain.c` begin after line 1470).
- Leads produced: none.

## d. Locking, RCU, races with vCPU or domain teardown, and use-after-free
- Checked `d->shutdown_lock` across `__domain_finalise_shutdown()` (`92`), `vcpu_check_shutdown()` (`112-123`), `domain_shutdown()` (`1089-1122`), and `domain_resume()` (`1137-1149`): lock held around all `is_shutting_down`, `is_shut_down`, `shutdown_code`, and `paused_for_shutdown` updates.
- Checked Dekker `smp_mb()` pairing between `domain_shutdown()` (`1104-1116`), `vcpu_start_shutdown_deferral()` (`1159-1162`), and `vcpu_end_shutdown_deferral()` (`1169-1172`): ensures concurrent shutdown and IOREQ deferral cannot miss pausing a vCPU or double-increment `v->pause_count`.
- Checked `domlist_update_lock` and `domlist_read_lock` RCU discipline in `domain_create()` (`770-779`), `domid_to_domain()` (`912-925`), `get_domain_by_id()` (`927-940`), `rcu_lock_domain_by_id()` (`943-956`), `knownalive_domain_from_domid()` (`958-969`), `domain_destroy()` (`1242-1268`), and `complete_domain_destroy()` (`1176-1239`):
  - `rcu_lock_domain_by_id()` nests `rcu_lock_domain(d)` before `rcu_read_unlock(&domlist_read_lock)`, keeping per-CPU `rcu_lock_cnt > 0` across handoff.
  - `knownalive_domain_from_domid()` is called solely by `release_grant_for_copy()` (`xen/common/grant_table.c:2555`) while `td` has an active RCU lock and a pinned page reference released only afterward (`grant_table.c:2986` before `2995`).
  - `get_domain_by_id()` (`927-940`) holds `domlist_read_lock` across `get_domain(d)` (preventing UAF), but does not check `d->is_dying` and allows `get_domain()` to increment `d->refcnt` on dying/dead domains (even `0 -> 1` before `domain_destroy()`'s `atomic_cmpxchg(&d->refcnt, 0, DOMAIN_DESTROYED)` at `1249`). Reached pre-XSM via `XEN_DOMCTL_set_target` (`xen/common/domctl.c:513`), allowing concurrent attacker vCPUs to keep a victim domain pinned in `domain_list`/`domain_hash` indefinitely.
- Checked `domain_create()` (`770-781`): `memcpy(d->handle, config->handle, sizeof(d->handle))` runs after insertion into `domain_list`/`domain_hash` (dom0-only domain creation under `domctl_lock`, domain still paused).
- Checked `domain_pause_by_systemcontroller_nosync()` (`1396-1399`) vs `domain_unpause_by_systemcontroller()` (`1401-1436`): `controller_pause_count` is updated before `_domain_pause()` / `domain_unpause()`. Standard domctl callers serialize on `domctl_lock`, while `domain_pause_for_debugger()` (`xen/arch/x86/gdbsx.c:175`) does not hold `domctl_lock`, but requires dom0 to set `d->debugger_attached` via `XEN_DOMCTL_setdebugging` (off under Qubes defaults).
- Checked `domain_pause_except_self()` (`1438-1456`): uses `spin_trylock(&d->hypercall_deadlock_mutex)` returning `-ERESTART` to prevent ABBA deadlock between two vCPUs of the same domain.
- Leads produced: `X43-0010R-01`.

## e. Reference counts
- Checked `get_domain_by_id()` (`927-940`) and `get_domain()` (`xen/include/xen/sched.h:687-699`) with callers `XEN_DOMCTL_set_target` (`xen/common/domctl.c:513,531`) and `xenoprof` (`xen/common/xenoprof.c:452,475`): `XEN_DOMCTL_set_target` calls `get_domain_by_id()` before `xsm_set_target()`, allowing unprivileged guests to acquire/release references on arbitrary domains (including dying/dead domains with `refcnt == 0`) and pin them against `domain_destroy()`.
- Checked `rcu_lock_domain_by_id()` (`943-956`), `rcu_lock_domain_by_any_id()` (`971-976`), `rcu_lock_remote_domain_by_id()` (`978-990`), and `rcu_lock_live_remote_domain_by_id()` (`992-1005`): `rcu_lock_current_domain()` and `rcu_lock_domain()` both skip `rcu_read_lock` for `d == current->domain`, matching `rcu_unlock_domain()`; error paths at `985` and `1000` release the acquired RCU lock before returning.
- Checked `vmtrace_alloc_buffer()` (`154-197`) and `vmtrace_free_buffer()` (`136-152`): `alloc_domheap_pages` + `get_page_and_type` matched by `put_page_alloc_ref` + `put_page_and_type` on teardown and error rollback (`190-194`); `v->vmtrace.pg` set only after all page refs succeed (`180`).
- Checked `domain_kill()` (`1047`) and `complete_domain_destroy()` (`1225-1226`): drops initial domain creation ref after `DOMDYING_dead` and `vm_event_cleanup()`, and drops `d->target` ref once during RCU destruction.
- Leads produced: `X43-0010R-01`.

## f. Error paths leaving state half-updated
- Checked `vmtrace_alloc_buffer()` (`183-196`), `vcpu_create()` (`292-303`), and `domain_create()` (`786-823`): ordered cleanup via `fail_sched`/`fail_wq` and `init_status` flags (`INIT_arch`, `INIT_gnttab`, `INIT_evtchn`, `INIT_watchdog`), restoring `hardware_domain = old_hwdom` (`791-792`) and freeing `d->vcpu` (`797-801`).
- Checked `rcu_lock_remote_domain_by_id()` (`978-990`) and `rcu_lock_live_remote_domain_by_id()` (`992-1005`): on `-EPERM` (`986`) and `-EINVAL` (`1001`), `*d` is unlocked but not cleared back to `NULL`. Inspected every caller in `r43` (`xen/arch/x86/hvm/dm.c:354`, `xen/common/memory.c:1279`, `xen/arch/x86/mm/p2m.c:1894`, `xen/common/sched/cpupool.c:931`, `xen/common/mem_access.c:42`, `xen/common/domain.c:995`): all return immediately on non-zero return without using `*d`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked `domain_teardown()` (`410-490`) and `domain_kill()` (`1007-1055`): dom0-only; `d->teardown.val` and `d->teardown.vcpu` preserve progress across `-ERESTART` in `gnttab_release_mappings`, `vcpu_teardown`, and `arch_domain_teardown`; `cpupool_move_domain` failure returns `-ERESTART` (`1037`) before `DOMDYING_dead`.
- Checked `domid_to_domain()` (`916-922`): bucket chain length is bounded by dom0-created domain count divided by 256.
- Checked `for_each_vcpu` loops in `__domain_finalise_shutdown()` (`97`), `domain_shutdown()` (`1108`), `_domain_pause()` (`1336,1339`), `domain_unpause()` (`1363`), `domain_pause_except_self()` (`1447`), and `domain_unpause_except_self()` (`1464`): bounded by dom0-configured `d->max_vcpus`.
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `r43/xen/.config`: `# CONFIG_DEBUG is not set`, so `ASSERT()` compiles out in release builds.
- Checked `ASSERT(v != current)` in `vcpu_pause()` (`1272`) and `ASSERT(d != current->domain)` in `domain_pause()` (`1347`): verified guest-reachable callers (`vlapic_init_sipi_one()` runs in a tasklet where `current` is idle/tasklet context; `domain_pause_except_self()` skips `v == curr`; `hvm_s3_suspend()` / `hvmop_set_param()` reject `d == current->domain`; `domctl.c` checks `d != current->domain` / `v != current`).
- Checked `BUG_ON(!spin_is_locked(&d->shutdown_lock))` (`92`): both callers (`112`, `1089`) acquire `d->shutdown_lock`.
- Checked `BUG_ON(prev_id < 0)` (`282`): dom0/boot `vcpu_create()` guarded by `234`.
- Checked `BUG_ON(!d->is_dying)` (`415`, `499`, `1246`), `BUG_ON(atomic_read(&d->refcnt) != DOMAIN_DESTROYED)` (`500`), and `BUG()` (`486`): reachable only after `domain_kill()` or `domain_create()` failure sets `d->is_dying` and drops refs.
- Checked `panic()` (`629`, `837`, `869`, `878`): boot/hwdom initialization only.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- Checked lines `1-1470` of `xen/common/domain.c`: no structures are copied to guest memory in this chunk.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked `r43/xen/.config`: `CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y` (32-bit HVM guests).
- Checked `do_sched_op_compat()` (`xen/arch/x86/compat.c:42`) -> `domain_shutdown(current->domain, (u8)arg)`: truncates `arg` to `u8`, matching 64-bit `SCHEDOP_shutdown`.
- Checked multi-vCPU interactions in `domain_shutdown()` / `vcpu_check_shutdown()` / `vcpu_start_shutdown_deferral()` / `vcpu_end_shutdown_deferral()` (`88-124`, `1080-1125`, `1154-1173`) and `domain_pause_except_self()` (`1438-1456`).
- Checked PV vs HVM/PVH exposure: `XEN_DOMCTL_set_target` (`xen/common/domctl.c:521`), `do_dm_op()` (`xen/arch/x86/hvm/dm.c:359`), and `mem_access_memop()` (`xen/common/mem_access.c:47`) check `is_hvm_domain()` / `p2m_mem_access_sanity_check()` after `get_domain_by_id()` / `rcu_lock_*remote_domain_by_id()` and before XSM checks, allowing unprivileged PV, HVM, and PVH callers to distinguish PV domains (dom0, PV64 stubdoms) from HVM/PVH qubes.
- Leads produced: `X43-0010R-01`, `X43-0010R-02`, `X43-0010R-03`.

## k. XSM checks for stub domains, driver domains, and unprivileged guests
- Checked `xen/include/xsm/dummy.h` (`# CONFIG_XSM is not set` in Qubes `r43/xen/.config`): `xsm_set_target` requires `XSM_PRIV`; `xsm_dm_op`, `xsm_domain_resource_map`, `xsm_mem_access`, `xsm_schedop_shutdown` require `XSM_DM_PRIV`; `xsm_map_gmfn_foreign` requires `XSM_TARGET`.
- Checked `get_domain_by_id()` (`927-940`): called by `do_domctl(XEN_DOMCTL_set_target)` (`xen/common/domctl.c:513`) before `xsm_set_target(XSM_PRIV, d, e)` (`domctl.c:524`), exposing refcount mutation and `-ESRCH`/`-EINVAL`/`-EOPNOTSUPP`/`-EPERM` discrimination to any unprivileged guest.
- Checked `rcu_lock_remote_domain_by_id()` (`978-990`): returns `-ESRCH` (line `981`) before `xsm_dm_op` (`dm.c:362`), `xsm_domain_resource_map` (`memory.c:1283`), and `xsm_map_gmfn_foreign` (`p2m.c:1903`).
- Checked `rcu_lock_live_remote_domain_by_id()` (`992-1005`): returns `-ESRCH` (via `995`) and `-EINVAL` on `(*d)->is_dying` (`998-1001`) before `xsm_mem_access` (`mem_access.c:50`).
- Checked `late_hwdom_init()` (`315`) and `domain_create()` (`685`, `734`): dom0-only; `domain_shutdown()` remote paths (`SCHEDOP_remote_shutdown`, `XEN_DMOP_remote_shutdown`): gated by `XSM_DM_PRIV`.
- Leads produced: `X43-0010R-01`, `X43-0010R-02`, `X43-0010R-03`.

## l. Chunk XSA history (`xsa-history.tsv`)
Checked all 16 XSAs listed for `xen/common/domain.c` in `/srv/lanes/xenwave/xsa-history.tsv`:
- `XSA-9` (`8e66050e3223`): `domain_create()` error-code handling — present (`xen/common/domain.c:787-788`, `823`).
- `XSA-20` (`dfa0cb6a14b3`): VCPU/timer overflow — outside `domain.c:1-1470` (`vcpu_set_singleshot_timer` / timer paths).
- `XSA-45` (`4939f9a6dee4`): preemptible `vcpu_reset()` — outside `1-1470` (`domain.c:1505+`).
- `XSA-60` (`62652c00efa5`): VMX CR0.CD handling — `domain_pause_nosync()` / `domain_unpause()` paired under `uc_lock` (`hvm.c:2262-2275`).
- `XSA-77` / `XSA-97` (`95e6d8222468`): preemptible log-dirty / domctl — dom0-only; `domain_teardown()` and `domain_kill()` support preemption.
- `XSA-149` (`d46896ebbb23`): freeing `d->vcpu` on `domain_create()` error path — present (`797-801`) and in `complete_domain_destroy()` (`1234`).
- `XSA-275`: checked `domain_create()` / `vcpu_create()` / `vmtrace_alloc_buffer()` error and rollback paths (`183-196`, `292-303`, `786-823`); no missing cleanup found in `1-1470`.
- `XSA-296` (`0bf9f8d3e399`): `hypercall_create_continuation()` — outside `1-1470`.
- `XSA-302` (`319f9a0ba94c`): PCI quarantine under `dom_io` — `setup_system_domains()` (`867`).
- `XSA-327` (`3fdc211b01b2`): `VCPUOP_register_vcpu_info` alignment — outside `1-1470`.
- `XSA-344` (`8fe7b5f9960f`): preemption in `evtchn_destroy()` — present (`domain_kill()` line `1030-1032`).
- `XSA-380` (`b1ee10be5625`): preemption in `gnttab_release_mappings()` — present (`domain_teardown()` line `459-462`).
- `XSA-492` (`960713dfd4a4` and `4a93d1fb4f`): `caps_lock` added to `domain_create()` (`644`) and `late_hwdom_init()` (`335-341`), and `XEN_DOMCTL_set_target` moved ahead of `domctl_lock_acquire()` and `xsm_domctl()` (`xen/common/domctl.c:511-533`). Moving `XEN_DOMCTL_set_target` ahead of `xsm_domctl()` introduced unprivileged guest reachability to `get_domain_by_id()` (`xen/common/domain.c:927-940`) before `xsm_set_target()` (`domctl.c:524`) — incomplete security fix!
- `XSA-502` (`2afa6fea9d9e`): `vnuma_replace(d, NULL)` in `domain_kill()` — present (`1023`).
- `XSA-552` (Qubes patches `0513-xsa552-4.19-1.patch`, `0514-xsa552-4.19-2.patch`): touches `xen/common/domain.c` lines `1641-1642` and `2052-2055`, outside lines `1-1470`.
- Leads produced: `X43-0010R-01` (regression introduced by XSA-492 commit `4a93d1fb4f`).
