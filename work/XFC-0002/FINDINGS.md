# Findings — C-0002 (`calib/2/xen/common/event_channel.c:1-1352`)

## LEAD C-0002-01 | calib/2/xen/common/event_channel.c:526 | Unconditional domain_deinit_states() on evtchn_bind_virq() error path frees host-global dom_state_changed without dom0 event_lock

- **Path from attacker to line:**
  1. Untrusted guest (HVM, PVH, PV64 stubdom, or driver domain) invokes `__HYPERVISOR_event_channel_op(EVTCHNOP_bind_virq, arg)` (or `__HYPERVISOR_event_channel_op_compat` via `xen/arch/x86/compat.c:73`).
  2. `do_event_channel_op()` (`calib/2/xen/common/event_channel.c:1384-1391`) copies `struct evtchn_bind_virq` from guest and calls `evtchn_bind_virq(&bind_virq, 0)`.
  3. `evtchn_bind_virq()` (`calib/2/xen/common/event_channel.c:475-528`) validates `virq` and `vcpu`, acquires `write_lock(&d->event_lock)` for the calling guest `d`, skips `domain_init_states()` when `virq != VIRQ_DOM_EXC` (line 515), calls `evtchn_get_port(d, 0)` (line 522) -> `get_free_port(d)` (line 251), and on error (`rc < 0`, e.g., `-ENOSPC`) executes `domain_deinit_states(d)` at line 526.
  4. `domain_deinit_states(d)` (`xen/common/domain.c:169-174`) executes `XVFREE(dom_state_changed)` (`xen/include/xen/xvmalloc.h:73-77`), which reads the host-global `dom_state_changed` pointer, stores `NULL`, and calls `xvfree(_ptr_)`.

- **What the attacker controls and what goes wrong:**
  The attacker controls its own event channel occupancy (by allocating unbound or IPI ports up to `d->max_evtchn_port`, default 1023 under libxl, or `max_evtchns(d)`) and the `virq`/`vcpu` arguments to `EVTCHNOP_bind_virq` (any unbound per-vCPU VIRQ such as `VIRQ_DEBUG`, `VIRQ_TIMER`, `VIRQ_XENOPROF`, or `VIRQ_XENPMU` on a valid `vcpu`).

  In `calib/2/xen/common/event_channel.c:515-528`:
  ```c
    if ( virq == VIRQ_DOM_EXC )
    {
        rc = domain_init_states();
        if ( rc )
            goto out;
    }

    port = rc = evtchn_get_port(d, port);
    if ( rc < 0 )
    {
        gdprintk(XENLOG_WARNING, "EVTCHNOP failure: error %d\n", rc);
        domain_deinit_states(d);
        goto out;
    }
  ```
  And in `xen/common/domain.c:169-174`:
  ```c
  void domain_deinit_states(const struct domain *d)
  {
      ASSERT(rw_is_write_locked_by_me(&d->event_lock));

      XVFREE(dom_state_changed);
  }
  ```
  Line 526 is missing the `if ( virq == VIRQ_DOM_EXC )` guard that is present at line 515 and in `evtchn_close()` at line 761. Because `dom_state_changed` is a single host-global 4096-byte bitmap allocated when `dom0` (xenstored) binds `VIRQ_DOM_EXC` and protected by `lock_dom_exc_handler()` (`read_lock(&dom0->event_lock)`), calling `domain_deinit_states(d)` from an unprivileged guest `d` holding only `write_lock(&d->event_lock)` causes three distinct security failures:
  1. **Use-after-free read/write in Xen:** `domain_changed_state()` (`xen/common/domain.c:176-188`, called on domain create, shutdown — including guest-initiated `SCHEDOP_shutdown` — kill, and destroy) and `get_domain_state()` (`xen/common/domain.c:211-273`, called via `XEN_DOMCTL_get_domain_state`) hold only `read_lock(&dom0->event_lock)` while testing `dom_state_changed` and executing `set_bit()`, `find_next_bit()`, or `test_and_clear_bit()` on it. An untrusted guest freeing `dom_state_changed` concurrently via `xvfree()` produces an unsynchronized heap UAF read/write.
  2. **Double-free in Xen's allocator:** `XVFREE(p)` expands non-atomically (`void *_ptr_ = (p); (p) = NULL; xvfree(_ptr_);`). Two concurrent untrusted vCPUs or domains (or an untrusted guest racing with `dom0` closing `VIRQ_DOM_EXC`) can both load the same non-NULL `dom_state_changed` pointer before either writes `NULL` and both pass it to `xvfree()`, causing a double-free and host memory corruption or crash.
  3. **Persistent host-wide DoS of `XEN_DOMCTL_get_domain_state`:** Even without winning a race, `dom_state_changed` is permanently set to `NULL` while `dom0` still holds `VIRQ_DOM_EXC` bound. Subsequent domain state changes are dropped in `domain_changed_state()`, and `get_domain_state()` for `DOMID_XEN` (used by `xenstored` via `xenmanage_poll_changed_domain()` in `tools/xenstored/domain.c:773,1607`) permanently returns `-ENOENT` until `dom0` closes and rebinds `VIRQ_DOM_EXC`.
  Note that even in debug builds, `ASSERT(rw_is_write_locked_by_me(&d->event_lock))` passes because `d` is the untrusted guest whose own `event_lock` is held.

- **Preconditions under Qubes defaults:**
  - Any untrusted qube (PVH AppVM, HVM qube, PV64 stubdom, or driver domain) with kernel-level hypercall access.
  - Default Qubes Xen configuration (`CONFIG_XSM` disabled, standard `xenstored` running in dom0 with `VIRQ_DOM_EXC` bound via `tools/xenstored/domain.c:1735`). No special config, passthrough, or privilege is required.
  - Could not establish from source review alone whether a given Qubes dom0 xenstored build actively relies solely on `XEN_DOMCTL_get_domain_state` vs fallback polling when `dom_state_changed` is NULL; however, the UAF and double-free in Xen itself do not depend on xenstored polling, since `domain_changed_state()` runs in Xen on every domain creation/shutdown/kill/destroy and concurrent `XVFREE()` calls race directly on `xvfree()`.

- **Decisive observation for a lab test:**
  Observe `dom_state_changed` (or `XEN_DOMCTL_get_domain_state` polling in dom0 / hypervisor memory-debugging instrumentation) before and after an unprivileged guest fills its own event-channel port table to `-ENOSPC` and invokes `EVTCHNOP_bind_virq` for an unbound per-vCPU VIRQ. Before the call, `dom0` holds `VIRQ_DOM_EXC` bound and `XEN_DOMCTL_get_domain_state` reports changed domains; immediately after the guest's failed `EVTCHNOP_bind_virq` (`-ENOSPC`), `dom_state_changed` becomes `NULL` and `XEN_DOMCTL_get_domain_state` stops reporting domain state changes even though `dom0`'s `VIRQ_DOM_EXC` port remains bound. Under concurrent invocations across two vCPUs (or with concurrent domain state transitions), hypervisor heap debugging / sanitizer instrumentation observes double-free in `xvfree()` or use-after-free in `domain_changed_state()` / `get_domain_state()`.

- **Confidence:** `high` — the missing `if ( virq == VIRQ_DOM_EXC )` guard at line 526 is directly visible in source, contrasts directly with line 515 and line 761, `domain_deinit_states()` unconditionally executes non-atomic `XVFREE(dom_state_changed)`, `dom0` binds `VIRQ_DOM_EXC` at boot by default, and any unprivileged guest can deterministically trigger `evtchn_get_port() == -ENOSPC`.

---

## LEAD C-0002-02 | calib/2/xen/common/event_channel.c:329 | evtchn_alloc_unbound() acquires target domain write lock and allocates ports before xsm_evtchn_unbound()

- **Path from attacker to line:**
  1. Untrusted guest (HVM, PVH, PV64 stubdom, or driver domain) invokes `__HYPERVISOR_event_channel_op(EVTCHNOP_alloc_unbound, arg)` (or `__HYPERVISOR_event_channel_op_compat`) with `alloc.dom` set to another domain's ID (such as `0` for `dom0`, or another qube).
  2. `do_event_channel_op()` (`calib/2/xen/common/event_channel.c:1364-1371`) copies `struct evtchn_alloc_unbound` and calls `evtchn_alloc_unbound(&alloc_unbound, 0)`.
  3. `evtchn_alloc_unbound()` (`calib/2/xen/common/event_channel.c:325-342`) resolves `d = rcu_lock_domain_by_any_id(dom)`, takes `write_lock(&d->event_lock)` at line 329, runs `evtchn_get_port(d, 0)` -> `get_free_port(d)` -> `evtchn_allocate_port(d, port)` at line 331, and only calls `xsm_evtchn_unbound(XSM_TARGET, d, chn, alloc->remote_dom)` at line 340.

- **What the attacker controls and what goes wrong:**
  The attacker controls `alloc->dom` (any live `domid_t`) and `alloc->remote_dom`.

  In `calib/2/xen/common/event_channel.c:325-343`:
  ```c
    d = rcu_lock_domain_by_any_id(dom);
    if ( d == NULL )
        return -ESRCH;

    write_lock(&d->event_lock);

    port = rc = evtchn_get_port(d, port);
    if ( rc < 0 )
    {
        gdprintk(XENLOG_WARNING, "EVTCHNOP failure: error %d\n", rc);
        goto out;
    }

    chn = evtchn_from_port(d, port);

    rc = xsm_evtchn_unbound(XSM_TARGET, d, chn, alloc->remote_dom);
    if ( rc )
        goto out;
  ```
  Before any authorization check runs, an unprivileged domain targeting `dom0` (or another qube):
  1. Exclusively acquires `write_lock(&d->event_lock)` — a fair queued rwlock used by `dom0` on hot paths including `PHYSDEVOP_eoi` (`xen/arch/x86/physdev.c:209`) and `lock_dom_exc_handler()`. Holding the write lock across a full linear scan of `d`'s active event channels (`get_free_port` loops `0..d->max_evtchn_port`) allows multi-vCPU guests to contend and degrade `dom0->event_lock`.
  2. Mutates `d`'s hypervisor state when `d`'s currently allocated buckets are full (every 64 ports): `evtchn_allocate_port()` allocates a new 4 KiB event-channel bucket (and an optional 4 KiB group page) in Xen heap via `xzalloc_array()` and permanently increments `d->valid_evtchns` by 64 before `xsm_evtchn_unbound()` rejects the call with `-EPERM`. (`check_free_port()` reverts `d->active_evtchns`, leaving the new bucket allocated.)
  3. Distinguishes foreign domain existence (`-ESRCH`), dying state (`-EINVAL` from `get_free_port`), port exhaustion (`-ENOSPC`), and alive-with-free-port (`-EPERM`) prior to XSM rejection.

- **Preconditions under Qubes defaults:**
  - Any untrusted qube (PVH, HVM, PV64 stubdom, or driver domain) targeting `dom0` (`dom = 0`) or another qube's `domid`.
  - Default Qubes configuration (`CONFIG_XSM` disabled, so `xsm_evtchn_unbound` only checks `XSM_TARGET` via `xsm_default_action` and does not inspect or initialize `chn`).
  - Note: Under Flask (`CONFIG_XSM=y`), `flask_evtchn_unbound()` (`xen/xsm/flask/hooks.c:296`) writes `chn->ssid.flask_sid`, which is why the hook currently appears after `evtchn_get_port()`. Could not establish from source review alone how severe `dom0->event_lock` contention is in practice on real Qubes hardware under multi-vCPU guest hypercall storms.

- **Decisive observation for a lab test:**
  Compare target domain `valid_evtchns` and `dom0` `PHYSDEVOP_eoi` / `event_lock` latency when an unprivileged domU repeatedly invokes `EVTCHNOP_alloc_unbound` with `dom = 0` (or a target domU whose allocated buckets are currently full). Observe: (a) when the target has all ports in its existing buckets occupied, an unprivileged caller's rejected (`-EPERM`) `EVTCHNOP_alloc_unbound` causes `target->valid_evtchns` to increase by 64; (b) error codes distinguish `-EINVAL` (dying target) and `-ENOSPC` (full target) from `-EPERM` before authorization; and (c) sustained parallel calls from a domU increase wait latency on `dom0->event_lock`.

- **Confidence:** `low` — the pre-XSM write lock, bucket allocation, and return-code oracle are directly verified in code, but the impact is bounded (at most one 4 KiB bucket + optional 4 KiB group allocated per target domain; no memory corruption, privilege escalation, or cross-domain memory read/write; DoS is lock-contention degradation rather than a guaranteed host hang).
