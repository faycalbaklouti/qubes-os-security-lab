# Findings: X43-0010 (`xen/common/domain.c:1-1470`, tree `r43`)

## LEAD X43-0010R-01 | xen/common/domain.c:927 | get_domain_by_id() reachable pre-XSM via XEN_DOMCTL_set_target allows unprivileged refcount pinning of dying domains and cross-domain PV/HVM existence oracle

### Path from attacker to the line
1. Unprivileged HVM, PVH, stub, or driver domain invokes `HYPERVISOR_domctl` -> `do_domctl()` (`xen/common/domctl.c:323`).
2. `copy_from_guest(op, u_domctl, 1)` (`xen/common/domctl.c:330`) copies caller-controlled `op->interface_version`, `op->cmd`, `op->domain`, and `op->u.set_target.target`.
3. `op->interface_version != XEN_DOMCTL_INTERFACE_VERSION` (`xen/common/domctl.c:333`) passes when caller supplies the public constant `0x00000017` (`xen/include/public/domctl.h:24`).
4. `d = rcu_lock_domain_by_id(op->domain)` (`xen/common/domctl.c:370`) succeeds when caller supplies its own domid (or any existing domid, such as `0`).
5. `switch ( op->cmd )` (`xen/common/domctl.c:377`) dispatches `case XEN_DOMCTL_set_target:` (`xen/common/domctl.c:511`) before `xsm_domctl()` (`xen/common/domctl.c:568`).
6. `struct domain *e = get_domain_by_id(op->u.set_target.target)` (`xen/common/domctl.c:513`) calls `get_domain_by_id()` (`xen/common/domain.c:927-940`) before `xsm_set_target(XSM_PRIV, d, e)` (`xen/common/domctl.c:524`).
7. `get_domain_by_id()` calls `domid_to_domain(dom)` (`xen/common/domain.c:933`) and `get_domain(d)` (`xen/common/domain.c:934`, defined at `xen/include/xen/sched.h:687-699`).

### What the attacker controls and what goes wrong
The attacker controls `op->domain` (e.g., own domid) and the arbitrary 16-bit `op->u.set_target.target` passed as `dom` to `get_domain_by_id()`.

`xen/common/domain.c:927-940`:
```c
struct domain *get_domain_by_id(domid_t dom)
{
    struct domain *d;

    rcu_read_lock(&domlist_read_lock);

    d = domid_to_domain(dom);
    if ( d && unlikely(!get_domain(d)) )
        d = NULL;

    rcu_read_unlock(&domlist_read_lock);

    return d;
}
```

`xen/include/xen/sched.h:687-699`:
```c
static always_inline bool get_domain(struct domain *d)
{
    int old, seen = atomic_read(&d->refcnt);
    do
    {
        old = seen;
        if ( unlikely(old & DOMAIN_DESTROYED) )
            return false;
        seen = atomic_cmpxchg(&d->refcnt, old, old + 1);
    }
    while ( unlikely(seen != old) );
    return true;
}
```

`xen/common/domctl.c:511-533`:
```c
    case XEN_DOMCTL_set_target:
    {
        struct domain *e = get_domain_by_id(op->u.set_target.target);

        ret = -ESRCH;
        if ( !e )
            goto domctl_out_unlock_domonly;

        if ( d == e )
            ret = -EINVAL;
        else if ( !is_hvm_domain(e) )
            ret = -EOPNOTSUPP;
        else
            ret = xsm_set_target(XSM_PRIV, d, e);

        /* Hold reference on @e until we destroy @d. */
        if ( !ret && cmpxchgptr(&d->target, NULL, e) )
            ret = -EINVAL;

        if ( ret )
            put_domain(e);
        goto domctl_out_unlock_domonly;
    }
```

`xen/common/domain.c:1242-1250`:
```c
void domain_destroy(struct domain *d)
{
    struct domain **pd;

    BUG_ON(!d->is_dying);

    /* May be already destroyed, or get_domain() can race us. */
    if ( atomic_cmpxchg(&d->refcnt, 0, DOMAIN_DESTROYED) != 0 )
        return;
```

Consequences:
1. **[shown] Unprivileged cross-domain refcount acquisition and zombie-domain pinning against teardown:** Because `XEN_DOMCTL_set_target` calls `get_domain_by_id(op->u.set_target.target)` before `xsm_set_target()`, and neither `get_domain_by_id()` nor `get_domain()` rejects `d->is_dying != DOMDYING_alive` or `old == 0`, an unprivileged guest acquires a counted reference (`e->refcnt++`) on any hashed domain `e`, including one in `DOMDYING_dying` or `DOMDYING_dead` whose `domain_kill()` is finishing (`xen/common/domain.c:1043-1047`) or whose `refcnt` has just reached `0` prior to `domain_destroy()`'s `atomic_cmpxchg(&d->refcnt, 0, DOMAIN_DESTROYED)` (`xen/common/domain.c:1249`). With two or more vCPUs concurrently issuing `XEN_DOMCTL_set_target` for victim domid `e`, overlapping references keep `e->refcnt >= 1` (or resurrect `0 -> 1`), preventing `domain_destroy(e)` and `complete_domain_destroy(e)` from unlinking `e` from `domain_list`/`domain_hash` and freeing `struct domain`, `struct vcpu`s, `grant_table`, `arch_domain_destroy` resources, `evtchn_destroy_final`, `pirq_tree`, and `d->vcpu` for as long as the calls continue.
2. **[shown] Cross-domain existence and PV-vs-HVM/PVH domain-type oracle bypassing XSM (and upstream commit `a89ca7890165`):** Before `xsm_set_target(XSM_PRIV, d, e)` runs at `xen/common/domctl.c:524`, the return value distinguishes `-ESRCH` (domid absent or `DOMAIN_DESTROYED`), `-EINVAL` (`d == e`), `-EOPNOTSUPP` (`!is_hvm_domain(e)`, identifying PV domains such as dom0 and PV64 stub domains), and `-EPERM` (`is_hvm_domain(e)`, identifying HVM and PVH qubes). Because passing `op->domain = own_domid` always passes `do_domctl()`'s `rcu_lock_domain_by_id(op->domain)` check, this oracle remains effective even on newer upstream trees carrying commit `a89ca7890165`.
3. **[inferred] Unprivileged cross-domain cache-line contention on `struct domain.refcnt`:** Every unprivileged `XEN_DOMCTL_set_target` call executes two atomic RMW operations (`atomic_cmpxchg` in `get_domain()` and `lock; decl` in `put_domain()`) on the victim domain's `struct domain` cache line (which holds `refcnt` alongside `suspend_evtchn` and `is_dying`) for any target domain including dom0.
4. **[shown] Privileged callers of `get_domain_by_id()` can also receive a `DOMDYING_dead` domain:** Neither `get_domain_by_id()` nor its callers (`XEN_DOMCTL_set_target`, `xenoprof.c:452,475`) reject `d->is_dying != DOMDYING_alive`.

### Preconditions under Qubes defaults
- Domain type: any unprivileged HVM, PVH, PV64 stub, or driver domain.
- Config: `r43/xen/.config` has `# CONFIG_XSM is not set` (dummy policy in `xen/include/xsm/dummy.h`), so `xsm_set_target()` checks `is_control_domain(current->domain)` only after `get_domain_by_id()` and `!is_hvm_domain(e)`.
- Multi-vCPU pinning precondition: Qubes assigns 2 vCPUs by default (`qubes-core-admin/qubes/vm/qubesvm.py:903`: `default=default_with_template("vcpus", 2, active=False)`), which is sufficient for overlapping `get_domain_by_id()` calls across two vCPUs.
- Not established from source alone: the exact probability/duty cycle needed on a real multi-core host to keep a victim domain pinned across `domain_kill()` -> `put_domain()` without a 0-ref window where `domain_destroy()` wins `atomic_cmpxchg(0, DOMAIN_DESTROYED)`.

### Decisive observation for a lab test
1. Oracle check: from an unprivileged PVH or HVM qube invoking `HYPERVISOR_domctl` with `interface_version = 0x00000017`, `cmd = XEN_DOMCTL_set_target`, `domain = <own_domid>`, and `u.set_target.target` varied across domids: verify return codes are `-EOPNOTSUPP` for dom0 (`0`) and any running PV64 stub domain, `-EPERM` for another running PVH/HVM qube, `-EINVAL` for own domid, and `-ESRCH` for unused domids.
2. Teardown-pinning check: while a 2-vCPU unprivileged qube continuously issues the same `XEN_DOMCTL_set_target` call against a throwaway victim qube's domid, destroy the victim qube from dom0 (`xl destroy` / `qvm-kill`) and observe whether the victim persists in `xl list` in dying (`--d`) state (never completing `complete_domain_destroy()`) until the unprivileged qube stops issuing the hypercall, and transitions to gone immediately once it stops.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, 4.23-unstable): `git log -L :get_domain_by_id:xen/common/domain.c` shows `get_domain_by_id()` was last modified in `a87d6f0fbd00` (Dec 2022, unchanged since). `XEN_DOMCTL_set_target` was moved ahead of `xsm_domctl()` and `domctl_lock_acquire()` by XSA-492 commit `4a93d1fb4f` (`domctl: handle XEN_DOMCTL_set_target without acquiring domctl lock`, Jun 2026) and remains unfixed at `xen/common/domctl.c:510` in newest upstream (`4.23-unstable`). Upstream commit `a89ca7890165` (`domctl: error code adjustment for unpriv callers`, Jun 2026) masked `-ESRCH` to `-EPERM` only for `op->domain` at `domctl.c:358`, not for `XEN_DOMCTL_set_target`.
- `xsa-history.tsv`: lists `XSA-492` (`960713dfd4a4(+7)`), whose patch series (`4a93d1fb4f`) introduced this pre-XSM reachability of `get_domain_by_id()`.
- Tracker (`/srv/qubes-lab/tracker`): `grep` for `get_domain_by_id` and `XEN_DOMCTL_set_target` shows `work/XF44-0016/LEDGER.tsv:33` marked `get_domain_by_id` clean and `work/XF44-0161/FINDINGS.md:58` only noted `XEN_DOMCTL_set_target` domain lookup in passing as a related pre-XSM check; no advisory or lead documents the pre-XSM `get_domain_by_id()` refcount pinning or PV/HVM type oracle.

### Comparison with `r44`
Identical code in `r44`: `xen/common/domain.c:1227-1240` (`get_domain_by_id`), `xen/common/domctl.c:490-512` (`XEN_DOMCTL_set_target`, with `XEN_DOMCTL_INTERFACE_VERSION = 0x00000018`), and `xen/include/xen/sched.h:687-699` (`get_domain`).

### Variants
- `xenidx.py similar r43:xen/common/domain.c:get_domain_by_id -k 15`: checked hypervisor hits `domid_to_domain` (`domain.c:912`, internal helper), `rcu_lock_domain_by_id` (`domain.c:943`, pure RCU lookup; caller `do_domctl:370` has pre-XSM `-ESRCH` in `r43`, fixed upstream in `a89ca7890165`; callers `sched/core.c:1951` and `memory.c:1676` also check lookup before XSM), `knownalive_domain_from_domid` (`domain.c:958`, sole caller `grant_table.c:2555` holds page ref + RCU lock), `rcu_lock_domain_by_any_id` (`domain.c:971`), `rcu_lock_remote_domain_by_id` (`domain.c:978`, Lead `X43-0010R-02`), and `get_domain` (`sched.h:687`, other callers are `event_channel.c:990` `set_global_virq_handler` which is dom0-only and checks `d->is_dying != DOMDYING_alive`, and disabled `mem_sharing.c:1880`).
- `xenidx.py query --tree r43 "look up domain by domid and increment refcount or return ESRCH before XSM permission check" -k 15`: confirmed `get_domain_by_id`, `get_domain`, `rcu_lock_domain_by_id`, `rcu_lock_remote_domain_by_id`, and `rcu_lock_domain_by_any_id` are the full set of hypervisor domain-lookup helpers; `is_free_domid` (`domctl.c:51`) is dom0-only (`XEN_DOMCTL_createdomain`).
- Also checked all other callers of `get_domain_by_id()` in `r43`: `xen/common/xenoprof.c:452` (`add_active_list`) and `475` (`add_passive_list`) are gated by `current->domain != xenoprof_primary_profiler` (`xenoprof.c:734`, set only for `is_hardware_domain(d)` at `xenoprof.c:667`); `xen/arch/arm/static-evtchn.c:90-91` is Arm-only (not built).

### Optional features / modes / parameters
- `CONFIG_XSM`: disabled (`# CONFIG_XSM is not set` in `/srv/lanes/xenwave/trees/r43/xen/.config`); guest cannot change it.
- Guest vCPU count (`vcpus >= 2` for concurrent pinning): Qubes default is `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`, `default_with_template("vcpus", 2, active=False)`); guest cannot increase its vCPU count.
- `XEN_DOMCTL_INTERFACE_VERSION`: compile-time constant `0x00000017` in `r43` (`xen/include/public/domctl.h:24`); guest passes it directly in the hypercall argument.

### Ratings
- `defect: medium` — `XEN_DOMCTL_set_target` invokes `get_domain_by_id()` on an attacker-controlled domid before `xsm_set_target()`, and `get_domain_by_id()`/`get_domain()` permit incrementing `refcnt` on dying/dead domains (including `0 -> 1` resurrection), enabling both unprivileged zombie-domain pinning (preventing `domain_destroy()`/`complete_domain_destroy()`) and a cross-domain existence + PV/HVM type oracle bypassing XSM and `a89ca7890165`.
- `trigger under Qubes defaults: high` — reachable from any default unprivileged PVH or HVM qube (2 vCPUs by default, XSM off) with a single standard `HYPERVISOR_domctl` call and no special configuration.

---

## LEAD X43-0010R-02 | xen/common/domain.c:978 | rcu_lock_remote_domain_by_id() returns -ESRCH before caller XSM checks, exposing remote domain existence to unprivileged guests

### Path from attacker to the line
1. Path A (`HYPERVISOR_dm_op`): any unprivileged HVM, PVH, stub, or driver domain calls `HYPERVISOR_dm_op` -> `do_dm_op()` (`xen/common/dm.c:22`, copies `nr_bufs` buffer descriptors at `dm.c:38`) -> `dm_op()` (`xen/arch/x86/hvm/dm.c:324`) -> `rcu_lock_remote_domain_by_id(op_args->domid, &d)` (`xen/arch/x86/hvm/dm.c:354`, before `!is_hvm_domain(d)` at `dm.c:359` and `xsm_dm_op(XSM_DM_PRIV, d)` at `dm.c:362`).
2. Path B (`HYPERVISOR_memory_op(XENMEM_acquire_resource)`): any unprivileged guest (when `arch_acquire_resource_check(currd)` passes, which is true for default guests without altp2m/nestedhvm per `xen/arch/x86/mm/p2m-basic.c:212`) calls `do_memory_op()` (`xen/common/memory.c:1866`) -> `acquire_resource()` (`xen/common/memory.c:1248`) -> `rcu_lock_remote_domain_by_id(xmar.domid, &d)` (`xen/common/memory.c:1279`, before `xsm_domain_resource_map(XSM_DM_PRIV, d)` at `memory.c:1283`).
3. Path C (`HYPERVISOR_memory_op(XENMEM_add_to_physmap)` with `XENMAPSPACE_gmfn_foreign`): reaches `p2m_add_foreign()` (`xen/arch/x86/mm/p2m.c:1894`) -> `rcu_lock_remote_domain_by_id(foreigndom, &fdom)` before `xsm_map_gmfn_foreign()` (`p2m.c:1903`).

### What the attacker controls and what goes wrong
The attacker supplies an arbitrary 16-bit `domid_t dom` (`op_args->domid`, `xmar.domid`, or `foreigndom`).

`xen/common/domain.c:978-990`:
```c
int rcu_lock_remote_domain_by_id(domid_t dom, struct domain **d)
{
    if ( (*d = rcu_lock_domain_by_id(dom)) == NULL )
        return -ESRCH;

    if ( *d == current->domain )
    {
        rcu_unlock_domain(*d);
        return -EPERM;
    }

    return 0;
}
```

`xen/arch/x86/hvm/dm.c:354-364`:
```c
    rc = rcu_lock_remote_domain_by_id(op_args->domid, &d);
    if ( rc )
        return rc;

    rc = -EINVAL;
    if ( !is_hvm_domain(d) )
        goto out;

    rc = xsm_dm_op(XSM_DM_PRIV, d);
    if ( rc )
        goto out;
```

Consequences:
1. **[shown] Cross-domain existence oracle before XSM:** `rcu_lock_remote_domain_by_id()` returns `-ESRCH` when `dom` does not correspond to a hashed domain, whereas existing remote domains proceed to the caller's XSM hook (`-EPERM` for unprivileged callers), allowing any guest to enumerate all active domids on the host and track qube starts/stops.
2. **[shown] Cross-domain PV-vs-HVM/PVH type oracle via `dm_op()`:** Immediately after `rcu_lock_remote_domain_by_id()` succeeds in `dm_op()` (`xen/arch/x86/hvm/dm.c:359`), `!is_hvm_domain(d)` returns `-EINVAL` before `xsm_dm_op()` (`dm.c:362`), distinguishing PV domains (dom0 and PV64 stubdoms: `-EINVAL`) from HVM/PVH qubes (`-EPERM`) and absent domids (`-ESRCH`).

### Preconditions under Qubes defaults
- Domain type: any unprivileged HVM, PVH, PV64 stub, or driver domain.
- Config: `r43/xen/.config` has `# CONFIG_XSM is not set` (dummy policy); `HYPERVISOR_dm_op` and `XENMEM_acquire_resource` are unconditionally available (`arch_acquire_resource_check()` returns true when altp2m and nested HVM are off, which is the Qubes default).
- Nothing remains unestablished for reachability.

### Decisive observation for a lab test
From an unprivileged PVH or HVM qube calling `HYPERVISOR_dm_op(domid, 1, &buf)` (with a valid 1-element `xen_dm_op_buf_t` descriptor) or `XENMEM_acquire_resource(domid, pad=0, frame=0, nr_frames=0)` across candidate domids: observe `-ESRCH` for unused domids, `-EINVAL` (in `dm_op`) for dom0 and PV64 stub domains, and `-EPERM` for other running PVH/HVM qubes (and own domid).

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, 4.23-unstable): `git log -L :rcu_lock_remote_domain_by_id:xen/common/domain.c` shows the function is unchanged since commit `02be82737e` (`xen: Add versions of rcu_lock_*_domain without IS_PRIV`). Not fixed upstream (unlike `do_domctl()` which received commit `a89ca7890165` on 2026-06-16 to return `-EPERM` instead of `-ESRCH` to unprivileged callers).
- `xsa-history.tsv`: no XSA covers `rcu_lock_remote_domain_by_id()`.
- Tracker (`/srv/qubes-lab/tracker`): already recorded for `r44` in `work/XF44-0016/FINDINGS.md` (`X44-0016-01`); no published advisory in `advisories/` yet.

### Comparison with `r44`
Identical code in `r44` at `xen/common/domain.c:1278-1290`.

### Variants
- `xenidx.py similar r43:xen/common/domain.c:rcu_lock_remote_domain_by_id -k 12`: checked `rcu_lock_live_remote_domain_by_id` (`domain.c:992`, Lead `X43-0010R-03`), `rcu_lock_domain_by_id` (`domain.c:943`, callers `do_domctl:370`, `SCHEDOP_remote_shutdown` at `sched/core.c:1951`, and `XENMEM_claim_pages` at `memory.c:1676` also leak existence before XSM outside this chunk), `rcu_lock_domain_by_any_id` (`domain.c:971`, callers in `event_channel.c` and `memory.c` return `-ESRCH` before XSM outside this chunk), `get_domain_by_id` (`domain.c:927`, Lead `X43-0010R-01`), and `gnttab_copy_lock_domain` (`grant_table.c:2924`, inherent to grant operations).
- `xenidx.py query --tree r43 "remote domain lookup checking is_dying or returning ESRCH before xsm permission check" -k 12`: top hypervisor hits were `rcu_lock_remote_domain_by_id` (rank 1) and `rcu_lock_live_remote_domain_by_id` (rank 2); remaining hits were `xenstored` and XSM dummy wrappers.

### Optional features / modes / parameters
- `CONFIG_XSM`: disabled (`# CONFIG_XSM is not set` in `/srv/lanes/xenwave/trees/r43/xen/.config`); guest cannot change it.
- `altp2m` / `nestedhvm` (relevant only to Path B `acquire_resource` and Path C `p2m_add_foreign`, not Path A `dm_op`): disabled by default in Qubes (dom0-configured); guest cannot enable them.

### Ratings
- `defect: low` — returns `-ESRCH` ahead of XSM checks, leaking cross-domain existence (and with `dm_op()`, PV-vs-HVM type); same low-severity information-disclosure class upstream fixed in `do_domctl()` via `a89ca7890165`.
- `trigger under Qubes defaults: high` — any unprivileged HVM, PVH, stub, or driver domain reaches `HYPERVISOR_dm_op` and `XENMEM_acquire_resource` under Qubes defaults with no special settings.

---

## LEAD X43-0010R-03 | xen/common/domain.c:992 | rcu_lock_live_remote_domain_by_id() returns -ESRCH and -EINVAL (is_dying) before xsm_mem_access(), exposing remote domain existence and teardown state

### Path from attacker to the line
1. Any unprivileged HVM, PVH, stub, or driver domain invokes `HYPERVISOR_memory_op` with `cmd = XENMEM_access_op` -> `do_memory_op()` (`xen/common/memory.c:1656`) -> `mem_access_memop()` (`xen/common/mem_access.c:31`).
2. `copy_from_guest(&mao, arg, 1)` (`xen/common/mem_access.c:39`) reads attacker-controlled `mao.domid`.
3. `rc = rcu_lock_live_remote_domain_by_id(mao.domid, &d)` (`xen/common/mem_access.c:42`) runs before `p2m_mem_access_sanity_check(d)` (`mem_access.c:47`) and `xsm_mem_access(XSM_DM_PRIV, d)` (`mem_access.c:50`).

### What the attacker controls and what goes wrong
The attacker supplies an arbitrary 16-bit `mao.domid`.

`xen/common/domain.c:992-1005`:
```c
int rcu_lock_live_remote_domain_by_id(domid_t dom, struct domain **d)
{
    int rv;
    rv = rcu_lock_remote_domain_by_id(dom, d);
    if ( rv )
        return rv;
    if ( (*d)->is_dying )
    {
        rcu_unlock_domain(*d);
        return -EINVAL;
    }

    return 0;
}
```

`xen/common/mem_access.c:42-52`:
```c
    rc = rcu_lock_live_remote_domain_by_id(mao.domid, &d);
    if ( rc )
        return rc;

    rc = -EINVAL;
    if ( !p2m_mem_access_sanity_check(d) )
        goto out;

    rc = xsm_mem_access(XSM_DM_PRIV, d);
    if ( rc )
        goto out;
```

Consequences:
1. **[shown] Cross-domain existence and dying-state oracle before XSM:** `rcu_lock_live_remote_domain_by_id()` returns `-ESRCH` when `dom` does not exist (line `995` -> `981`) and `-EINVAL` when `dom` exists and `(*d)->is_dying != 0` (lines `998-1001`), whereas a live HVM/PVH remote domain proceeds to `xsm_mem_access()` (`mem_access.c:50`) and returns `-EPERM` (on Intel VMX hosts where `cpu_has_vmx` is true per `xen/arch/x86/mm/mem_access.c:501`). Thus an unprivileged guest distinguishes absent domids (`-ESRCH`), dying domains or PV domains (`-EINVAL`), and live HVM/PVH domains (`-EPERM`) before any permission check.

### Preconditions under Qubes defaults
- Domain type: any unprivileged HVM, PVH, PV64 stub, or driver domain.
- Config: `r43/xen/.config` has `CONFIG_MEM_ACCESS=y` and `CONFIG_MEM_ACCESS_ALWAYS_ON=y`, and `# CONFIG_XSM is not set`.
- CPU note: `p2m_mem_access_sanity_check()` (`xen/arch/x86/mm/mem_access.c:501`) returns `is_hvm_domain(d) && cpu_has_vmx && hap_enabled(d)`. On Intel VMX hosts, live HVM/PVH domains return `-EPERM` while dying or PV domains return `-EINVAL`; on AMD SVM hosts (`!cpu_has_vmx`), all existing remote domains return `-EINVAL` after `rcu_lock_live_remote_domain_by_id()`, still distinguishing existing (`-EINVAL`) from non-existent (`-ESRCH`) domains.

### Decisive observation for a lab test
From an unprivileged PVH or HVM qube on an Intel VMX Qubes host calling `HYPERVISOR_memory_op(XENMEM_access_op, &mao)` with `mao.domid` sweeping domids: observe `-ESRCH` for unused domids, `-EPERM` for a live PVH/HVM qube, `-EINVAL` for dom0/PV64 stubdoms, and observe a live PVH/HVM qube's return code flip from `-EPERM` to `-EINVAL` as soon as `domain_kill()` sets `d->is_dying = DOMDYING_dying`, before flipping to `-ESRCH` once unlinked.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, 4.23-unstable): `git log -L :rcu_lock_live_remote_domain_by_id:xen/common/domain.c` shows the function is unchanged since commit `79cd41ecce` (`arch/x86: Add missing mem_sharing XSM hooks`). Not fixed upstream.
- `xsa-history.tsv`: no XSA covers `rcu_lock_live_remote_domain_by_id()`.
- Tracker (`/srv/qubes-lab/tracker`): already recorded for `r44` in `work/XF44-0016/FINDINGS.md` (`X44-0016-02`) and `work/XF44-0131/FINDINGS.md`; no published advisory in `advisories/` yet.

### Comparison with `r44`
Identical code in `r44` at `xen/common/domain.c:1292-1305`.

### Variants
- `xenidx.py similar r43:xen/common/domain.c:rcu_lock_live_remote_domain_by_id -k 12`: checked `rcu_lock_remote_domain_by_id` (Lead `X43-0010R-02`), `rcu_lock_domain_by_id`, `rcu_lock_domain_by_any_id`, `knownalive_domain_from_domid`, `get_domain_by_id` (Lead `X43-0010R-01`), and all callers of `rcu_lock_live_remote_domain_by_id()` in `r43`: `mem_access_memop()` (`xen/common/mem_access.c:42`, built), `mem_paging.c:439` (`# CONFIG_MEM_PAGING is not set`), and `mem_sharing.c` (`# CONFIG_MEM_SHARING is not set`).
- `xenidx.py query --tree r43 "remote domain lookup checking is_dying or returning ESRCH before xsm permission check" -k 12`: confirmed `rcu_lock_remote_domain_by_id` and `rcu_lock_live_remote_domain_by_id` are the two lookup helpers returning `-ESRCH`/`-EINVAL` before caller XSM checks.

### Optional features / modes / parameters
- `CONFIG_MEM_ACCESS` / `CONFIG_MEM_ACCESS_ALWAYS_ON`: enabled (`=y`) in `/srv/lanes/xenwave/trees/r43/xen/.config`; guest cannot change it.
- `CONFIG_XSM`: disabled (`# CONFIG_XSM is not set` in `/srv/lanes/xenwave/trees/r43/xen/.config`); guest cannot change it.
- `cpu_has_vmx`: hardware property of Intel VT-x hosts (distinguishes live HVM/PVH `-EPERM` from dying `-EINVAL`; AMD hosts still see `-ESRCH` vs `-EINVAL`); guest cannot change it.

### Ratings
- `defect: low` — leaks remote domain existence (`-ESRCH`) and `is_dying` teardown state (`-EINVAL`) ahead of `xsm_mem_access()`.
- `trigger under Qubes defaults: high` — `CONFIG_MEM_ACCESS=y` is enabled in Qubes `r43/xen/.config` and `XENMEM_access_op` is callable by any unprivileged qube.
