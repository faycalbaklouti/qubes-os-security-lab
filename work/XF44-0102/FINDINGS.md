# Findings — X44-0102 (`xen/common/event_channel.c:1-1353`)

## LEAD X44-0102-01 | xen/common/event_channel.c:330 | evtchn_alloc_unbound() locks and allocates ports/buckets on arbitrary foreign domain before xsm_evtchn_unbound()

- **Path:** Any guest hypercall `HYPERVISOR_event_channel_op(EVTCHNOP_alloc_unbound, arg)` -> `do_event_channel_op()` (`xen/common/event_channel.c:1366-1370`) (or PV64 stubdom via `do_event_channel_op_compat()` at `xen/arch/x86/compat.c:69-74`) -> `evtchn_alloc_unbound(&alloc_unbound, 0)` (`xen/common/event_channel.c:319-362`) -> `evtchn_get_port(d, 0)` (`:332`) -> `get_free_port(d)` (`:251-269`) -> `evtchn_allocate_port(d, port)` (`:200-249`) -> `alloc_evtchn_bucket()` (`:166-189`).
- **Attacker control and defect:** The guest controls `alloc->dom` (`domid_t`). Before `xsm_evtchn_unbound(XSM_TARGET, d, chn, alloc->remote_dom)` (`:341`) checks authorization, Xen looks up `d`, acquires `write_lock(&d->event_lock)`, and runs `evtchn_get_port(d, 0)`:
  ```c
  /* xen/common/event_channel.c:326-343 */
  d = rcu_lock_domain_by_any_id(dom);
  if ( d == NULL )
      return -ESRCH;

  write_lock(&d->event_lock);

  port = rc = evtchn_get_port(d, port);
  if ( rc < 0 )
      goto out;

  chn = evtchn_from_port(d, port);

  rc = xsm_evtchn_unbound(XSM_TARGET, d, chn, alloc->remote_dom);
  if ( rc )
      goto out;
  ```
  - `shown`: Acquires exclusive `write_lock(&d->event_lock)` on any existing domain (including dom0) and linearly scans `d`'s ports via `get_free_port(d)` before `-EPERM`.
  - `shown`: When `d`'s currently valid buckets are full, `evtchn_allocate_port()` allocates a new 4 KiB `struct evtchn` bucket (and a 4 KiB `evtchn_group` page at group boundaries) from Xen heap and permanently increases `d->valid_evtchns`; `check_free_port()` (`:357`) only reverts `d->active_evtchns`.
  - `shown`: Leaks foreign domain existence and state before XSM (`-ESRCH` absent, `-EINVAL` dying, `-ENOSPC` full, vs `-EPERM` alive with free port).
  - `inferred`: Concurrent calls from multi-vCPU untrusted qubes targeting `dom=0` contend `dom0->event_lock`, delaying dom0 event-channel management and `PHYSDEVOP_eoi` read-locks.
- **Preconditions (Qubes defaults):** Any HVM/PVH qube, stubdom, or driver domain. `CONFIG_XSM` is off (`dummy.h:297-302` ignores `chn` and checks only `XSM_TARGET`). Could not establish exact worst-case dom0 stall latency without lab measurement.
- **Decisive observation:** Issuing `EVTCHNOP_alloc_unbound` from an unprivileged qube with `dom=0` returns `-EPERM` (vs `-ESRCH` for unused domids), increases `dom0->valid_evtchns` by `EVTCHNS_PER_BUCKET` if dom0's allocated buckets are full, and measurably increases `dom0->event_lock` contention under parallel calls.
- **Duplicate search:** `git log -L :evtchn_alloc_unbound:xen/common/event_channel.c` in `/srv/qubes-lab/repos/xen` (4.23-unstable) shows unchanged code (last commit `1cb7949b37`). `xsa-history.tsv` has no fix for pre-XSM foreign locking/allocation (XSA-47 addressed dangling pointers on XSM failure). Tracker grep: `XF44-0016/FINDINGS.md:42` notes calibration chunk `XFC-0002` flagged a pre-XSM oracle in `evtchn_alloc_unbound`, and `:48` notes pre-XSM `-ESRCH` across `rcu_lock_domain_by_any_id` callers.
- **r43 comparison:** Same code in `r43` (`xen/common/event_channel.c:307-350`).
- **Variants:** Checked `xenidx.py similar r44:xen/common/event_channel.c:evtchn_alloc_unbound` and `query "acquire domain lock or allocate resource for guest-specified remote domain before xsm permission check"`: `evtchn_bind_interdomain` (see `X44-0102-02`) and `evtchn_status` (see `X44-0102-03`) share pre-authorization foreign locking/oracles; `EVTCHNOP_reset` (`:1466-1474`) returns `-ESRCH` before `xsm_evtchn_reset` but takes no lock before XSM; `alloc_unbound_xen_event_channel` (`:1517`) is internal-only.
- **Optional features/defaults:** `CONFIG_XSM` is unset (`xen/.config`); dom0 `max_evtchn_port` is `INT_MAX` (`xen/arch/x86/setup.c:1043`, `event_channel.c:1629`), guest default `event_channels` is `1023` (`tools/libs/light/libxl_create.c:278`, not overridden in `qubes-core-admin`, not guest-modifiable).
- **Ratings:** `defect: medium` (pre-XSM write-lock, unauthorized heap bucket allocation in foreign domain, and domain-state oracle); `trigger under Qubes defaults: high` (directly reachable from any unprivileged qube with no special setup).

## LEAD X44-0102-02 | xen/common/event_channel.c:399 | evtchn_bind_interdomain() holds remote write_lock(&rd->event_lock) across caller's evtchn_get_port(ld) scan and heap allocation before checking rport

- **Path:** Any guest hypercall `HYPERVISOR_event_channel_op(EVTCHNOP_bind_interdomain, arg)` -> `do_event_channel_op()` (`xen/common/event_channel.c:1376-1380`) (or PV64 stubdom via `do_event_channel_op_compat()` at `xen/arch/x86/compat.c:63-74`) -> `evtchn_bind_interdomain(&bind_interdomain, current->domain, 0)` (`xen/common/event_channel.c:386-472`) -> `evtchn_get_port(ld, 0)` (`:411`).
- **Attacker control and defect:** The guest supplies `bind->remote_dom` (e.g., `0` for dom0) and `bind->remote_port`, and controls how many of its own ports are occupied. Xen acquires `write_lock(&rd->event_lock)` and then scans/allocates `ld`'s local port before checking whether `rd` has an unbound channel for `ld`:
  ```c
  /* xen/common/event_channel.c:395-431 */
  if ( (rd = rcu_lock_domain_by_any_id(rdom)) == NULL )
      return -ESRCH;
  ... /* acquires write_lock(&ld->event_lock) and write_lock(&rd->event_lock) */
  lport = rc = evtchn_get_port(ld, lport);
  ...
  rchn = _evtchn_from_port(rd, rport);
  if ( !rchn || (rchn->state != ECS_UNBOUND) ||
       (rchn->u.unbound.remote_domid != ld->domain_id) )
  ```
  - `shown`: Holds exclusive `write_lock(&rd->event_lock)` on an unrelated domain `rd` across `get_free_port(ld)`'s full linear scan (up to `ld->max_evtchn_port`) and any bucket/group allocation for `ld` even when `rport` is invalid or unauthorized.
  - `shown`: Leaks domain existence (`-ESRCH` vs `-EINVAL`/`-ENOSPC`).
  - `inferred`: Lets an attacker amplify `rd->event_lock` write-lock hold duration against dom0 by occupying its own local ports before calling `EVTCHNOP_bind_interdomain` in parallel.
- **Preconditions (Qubes defaults):** Any HVM/PVH qube, stubdom, or driver domain. Default `ld->max_evtchn_port` is 1023 (`tools/libs/light/libxl_create.c:278`). Exact contention impact on dom0 under 1023-port scans is unmeasured without a lab run.
- **Decisive observation:** From an unprivileged qube with ports 1..1023 occupied, repeated `EVTCHNOP_bind_interdomain(remote_dom=0, remote_port=0)` calls return `-ENOSPC` (or `-EINVAL` with one free high port) while delaying concurrent dom0 `event_lock` operations.
- **Duplicate search:** `git log -L :evtchn_bind_interdomain:xen/common/event_channel.c` in `/srv/qubes-lab/repos/xen` (4.23-unstable) shows unchanged code (last commit `e5ba5165ca`). Not in `xsa-history.tsv`. Tracker grep found no prior finding for `evtchn_bind_interdomain` lock-hold ordering.
- **r43 comparison:** Same code in `r43` (`xen/common/event_channel.c:375-461`).
- **Variants:** Checked `xenidx.py similar r44:xen/common/event_channel.c:evtchn_bind_interdomain` and the cross-domain lock query: `evtchn_alloc_unbound` (`X44-0102-01`) and `evtchn_status` (`X44-0102-03`) are the related sites in this chunk; `evtchn_close` (`:780`) only locks `d2` after verifying `chn1` is already `ECS_INTERDOMAIN` with `d2`.
- **Optional features/defaults:** `event_channels` defaults to `1023` in `tools/libs/light/libxl_create.c:278` (not overridden in `qubes-core-admin`, not changeable by guest); FIFO ABI is guest-selectable via `EVTCHNOP_init_control` but capped by `d->max_evtchn_port`.
- **Ratings:** `defect: low` (lock-hold amplification on foreign `event_lock` and domain-existence oracle, no memory safety or privilege boundary break); `trigger under Qubes defaults: high` (directly reachable from any unprivileged qube).

## LEAD X44-0102-03 | xen/common/event_channel.c:1136 | evtchn_status() checks _evtchn_from_port() and takes read_lock(&d->event_lock) before xsm_evtchn_status(), leaking foreign domain existence and valid_evtchns

- **Path:** Any guest hypercall `HYPERVISOR_event_channel_op(EVTCHNOP_status, arg)` -> `do_event_channel_op()` (`xen/common/event_channel.c:1432-1436`) (or PV64 stubdom via `do_event_channel_op_compat()` at `xen/arch/x86/compat.c:68-74`) -> `evtchn_status(&status)` (`xen/common/event_channel.c:1124-1187`).
- **Attacker control and defect:** The guest supplies arbitrary `status->dom` and `status->port`. Xen resolves `d`, checks `port < d->valid_evtchns` via `_evtchn_from_port()`, and acquires `read_lock(&d->event_lock)` before calling `xsm_evtchn_status(XSM_TARGET, d, chn)`:
  ```c
  /* xen/common/event_channel.c:1132-1147 */
  d = rcu_lock_domain_by_any_id(dom);
  if ( d == NULL )
      return -ESRCH;

  chn = _evtchn_from_port(d, port);
  if ( !chn )
  {
      rcu_unlock_domain(d);
      return -EINVAL;
  }

  read_lock(&d->event_lock);

  rc = xsm_evtchn_status(XSM_TARGET, d, chn);
  if ( rc )
      goto out;
  ```
  - `shown`: Returns `-ESRCH` for absent domids, `-EINVAL` when `port >= d->valid_evtchns`, and `-EPERM` when `port < d->valid_evtchns`, exposing all active domain IDs and each domain's exact `d->valid_evtchns` watermark.
  - `shown`: Acquires `read_lock(&d->event_lock)` on unauthorized domains (including dom0) before XSM denial.
  - `inferred`: Polling `d->valid_evtchns` on dom0 or sibling qubes leaks coarse cross-domain activity (bucket expansion as qubes/devices attach) and permits cross-domain read-lock contention.
- **Preconditions (Qubes defaults):** Any HVM/PVH qube, stubdom, or driver domain. `CONFIG_XSM` is off (`dummy.h:324-329` ignores `chn`).
- **Decisive observation:** From an unprivileged qube, `EVTCHNOP_status(dom=0, port=0)` returns `-EPERM`, `EVTCHNOP_status(dom=0, port=dom0_valid_evtchns)` returns `-EINVAL`, and unused domids return `-ESRCH`.
- **Duplicate search:** `git log -L :evtchn_status:xen/common/event_channel.c` in `/srv/qubes-lab/repos/xen` (4.23-unstable) shows unchanged ordering (last commit `2d8d7481ca`). Not in `xsa-history.tsv`. Tracker grep: `XF44-0016/FINDINGS.md:48` notes `-ESRCH` before XSM and `EXP-11369-SIDECHAN/proof/README.md:71-72` measured `evtchn_status` lock timing; the `-EINVAL` vs `-EPERM` `valid_evtchns` oracle is not separately tracked.
- **r43 comparison:** Same code in `r43` (`xen/common/event_channel.c:1084-1147`).
- **Variants:** Checked `xenidx.py similar r44:xen/common/event_channel.c:evtchn_status` and the cross-domain query: `evtchn_alloc_unbound` (`X44-0102-01`) and `evtchn_bind_interdomain` (`X44-0102-02`) share pre-XSM foreign lookup/locking; `domain_dump_evtchn_info` (`:1733`) is debug-keyhandler only.
- **Optional features/defaults:** `CONFIG_XSM` is unset (`xen/.config`, not guest-modifiable).
- **Ratings:** `defect: low` (metadata/existence oracle and pre-XSM read-lock, no memory corruption or secret data read); `trigger under Qubes defaults: high` (directly reachable from any unprivileged qube).
