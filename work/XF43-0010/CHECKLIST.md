# Bug-Class Checklist — X43-0010 (`xen/common/domain.c:1-1470`, r43)

- **a. Sizes, counts, indices, overflow, truncation, signedness, bounds**
  Checked `DOMAIN_HASH(_id)` masking (`domain.c:62,916`), `v->vcpu_id < XEN_LEGACY_MAX_VCPUS` (`domain.c:131`), `d->vmtrace_size >> PAGE_SHIFT` (`domain.c:147,168`), `d->shutdown_code` (`unsigned int` vs `SHUTDOWN_CODE_INVALID` `~0u` with `u8 reason`, `domain.c:1091`), `controller_pause_count` caps `[0, 255]` (`domain.c:1298,1318,1380,1410`), `d->pause_count`/`v->pause_count` pairing across guest callers (`domain.c:1273-1365`), `complete_domain_destroy` downward `max_vcpus` loops (`domain.c:1190,1221`), and `extra_guest_irqs` clamping (`domain.c:844-854`).
  Leads: none

- **b. Speculative array indexing (`array_index_nospec` / `evaluate_nospec`)**
  Checked all array accesses in lines 1-1470: `domain_hash[DOMAIN_HASH(dom)]` (`domain.c:776,778,916,1260`, masked to `0..255`), `shared_info(d, vcpu_info[v->vcpu_id])` (`domain.c:132`, internal `vcpu_id`), `d->vcpu[i]` (`domain.c:233,276,1192,1222`, internal/dom0 bounds), and `pg[i]` (`domain.c:149,169,192`, dom0 `vmtrace_size`). No guest-controlled unchecked array index exists in this range.
  Leads: none

- **c. Guest memory double fetch and guest copy helpers**
  Scanned `xen/common/domain.c:1-1470` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_*`. None appear in lines 1-1470; guest-handle helpers begin after line 1470.
  Leads: none

- **d. Locking, RCU, teardown races, use-after-free**
  Checked `d->shutdown_lock` ordering and Dekker `smp_mb()` pairing across `__domain_finalise_shutdown`, `vcpu_check_shutdown`, `domain_shutdown`, `domain_resume`, and `vcpu_{start,end}_shutdown_deferral` (`domain.c:88-124,1080-1173`); `domlist_read_lock` to `d->rcu_lock` handoff and `domlist_update_lock` + `call_rcu` teardown in `domid_to_domain`, `rcu_lock_domain_by_id`, `domain_destroy`, and `complete_domain_destroy` (`domain.c:912-1005,1176-1268`); `domctl_lock` and `rspin_barrier(&d->domain_lock)` in `domain_kill` (`domain.c:1015-1021`); `hypercall_deadlock_mutex` trylock in `domain_pause_except_self` (`domain.c:1445-1450`); and `controller_pause_count` cmpxchg sequencing (`domain.c:1289-1327,1367-1436`).
  Leads: none

- **e. Reference counts and error-path leaks/underflows**
  Checked `get_domain` / `put_domain` and `DOMAIN_DESTROYED` cmpxchg in `get_domain_by_id`, `domain_kill`, `complete_domain_destroy`, and `domain_destroy` (`domain.c:934,1047,1226,1249`); `rcu_lock_domain` / `rcu_unlock_domain` pairing in `rcu_lock_*_domain_by_*id` and `late_hwdom_init` (`domain.c:321,348,943-1005`); and `get_page_and_type` / `put_page_alloc_ref` / `put_page_and_type` unwinding in `vmtrace_{alloc,free}_buffer` (`domain.c:147-196`).
  Leads: none

- **f. Error paths leaving state half-updated**
  Checked rollback paths in `vmtrace_alloc_buffer` (`domain.c:183-196`), `vcpu_create` (`domain.c:292-303`), `domain_create` (`domain.c:786-823`, including `rangeset_domain_destroy` null-head handling), `domain_kill` (`domain.c:1026-1052`), and `domain_pause_except_self` (`domain.c:1445-1446`).
  Leads: none

- **g. Hypercall continuations and preemption**
  Checked `domain_teardown` coroutine markers `PROGRESS`/`PROGRESS_VCPU` (`domain.c:422-487`), `domain_kill` `DOMDYING_dying` `-ERESTART` retries (`domain.c:1026-1037`), and `domain_pause_except_self` `-ERESTART` return on trylock contention (`domain.c:1445-1446`). No guest-controlled continuation counters exist in lines 1-1470.
  Leads: none

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` reachability**
  Audited every instance in lines 1-1470: `BUG_ON(!spin_is_locked(&d->shutdown_lock))` (`domain.c:92`), `BUG_ON(prev_id < 0)` (`domain.c:282`), `BUG_ON(!d->is_dying)` / `BUG()` / `DOMAIN_DESTROYED` (`domain.c:415,486,499-500,1246`), boot `panic()` calls (`domain.c:629,837,869,878`), `ASSERT_UNREACHABLE()` (`domain.c:236,299,819`), `ASSERT(v != current)` (`domain.c:1272`) and `ASSERT(d != current->domain)` (`domain.c:1347`, verified guest-reachable callers reject self-pause).
  Leads: none

- **i. Uninitialized data copied to guests**
  Checked all 47 functions in lines 1-1470 for copies to guest memory; no guest output buffers are written in this range.
  Leads: none

- **j. 32-bit compat, PV/HVM/PVH differences, and cross-vCPU state**
  Checked `CONFIG_PV32` (disabled in Qubes `xen/.config`), `CONFIG_COMPAT` (not referenced in lines 1-1470), `vcpu_info_reset` (`domain.c:126-134`), `domain_shutdown` / `vcpu_{start,end}_shutdown_deferral` across multi-vCPU HVM/PVH/PV64 guests (`domain.c:1080-1173`), and `domain_pause_nosync` / `domain_pause_except_self` (`domain.c:1351-1354,1438-1470`).
  Leads: none

- **k. XSM checks for stub domains and driver domains**
  Checked in-chunk hooks (`xsm_init_hardware_domain` at `domain.c:315`, `xsm_free_security_domain` at `domain.c:510`, `xsm_alloc_security_domain` at `domain.c:685`, `xsm_domain_create` at `domain.c:734`) and caller policies in `xen/include/xsm/dummy.h` (`XSM_PRIV` on lifecycle/pause domctls vs `XSM_DM_PRIV`/`XSM_TARGET` on stubdom-reachable `dm_op`, `SCHEDOP_remote_shutdown`, `XENMEM_access_op`, and `HVMOP_set_param`).
  Leads: none

- **l. Chunk XSA history (`xsa-history.tsv`)**
  Checked all 16 historical XSAs recorded for `xen/common/domain.c` (`XSA-9, 20, 45, 60, 77, 97, 149, 275, 296, 302, 327, 344, 380, 492, 502, 552`). Verified in-chunk fixes are intact in `r43`: `domain_create` error return (`XSA-9`, `domain.c:601-823`), `d->vcpu` free (`XSA-149`, `domain.c:800,1234`), `dom_io` quarantine setup (`XSA-302`, `domain.c:867`), preemptible `evtchn_destroy` and `gnttab_release_mappings` (`XSA-344`/`XSA-380`, `domain.c:459-462,1030`), `caps_lock` around `late_hwdom_init` rangeset swaps (`XSA-492`, `domain.c:335-341,644`), and `vnuma_replace(d, NULL)` in `domain_kill` (`XSA-502`, `domain.c:1023`). The `XSA-552` release4.3 patches (`513`, `514`) and `XSA-20/45/60/77/97/296/327` touch functions outside lines 1-1470 or other files.
  Leads: none
