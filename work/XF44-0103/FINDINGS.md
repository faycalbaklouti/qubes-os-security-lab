# Findings — X44-0103 (`xen/common/event_channel.c:1354-1823`)

## LEAD X44-0103-01 | xen/common/event_channel.c:1688 | Unlocked evtchn_fifo_destroy() in evtchn_destroy() races with stubdom EVTCHNOP_reset

### Path from attacker to the vulnerable line
Two concurrent paths operate on the same target HVM domain `d` (which has FIFO event channels enabled and `d->controller_pause_count > 0`):

1. **Attacker path (PV64 stub domain targeting its HVM domain `d`):**
   - `HYPERVISOR_event_channel_op(EVTCHNOP_reset, arg)` -> `do_event_channel_op()` (`xen/common/event_channel.c:1355,1458-1474`)
   - `copy_from_guest(&reset, arg, 1)` (`xen/common/event_channel.c:1463`) with `reset.dom = d->domain_id`
   - `d = rcu_lock_domain_by_any_id(reset.dom)` (`xen/common/event_channel.c:1466` -> `xen/common/domain.c:1271-1276,1243-1256`) — returns `d` even when `d->is_dying == DOMDYING_dying`
   - `xsm_evtchn_reset(XSM_TARGET, current->domain, d)` (`xen/common/event_channel.c:1470` -> `xen/include/xsm/dummy.h:331-336,78-105`) — returns `0` for `current->domain->target == d` (`XSM_DM_PRIV` fallthrough under `XSM_TARGET`)
   - `evtchn_reset(d, false)` (`xen/common/event_channel.c:1472` -> `1281-1335`) — checks `d->controller_pause_count` (`1286`), does not check `d->is_dying`, acquires `write_lock(&d->event_lock)` (`1319`), sees `d->active_evtchns <= d->xen_evtchns` and `d->evtchn_fifo != NULL` (`1323-1325`), and calls `evtchn_fifo_destroy(d)` (`1328`) -> `cleanup_control_block()` / `cleanup_event_array()` (`xen/common/event_fifo.c:511-544,705-712`).

2. **Concurrent teardown path (dom0 destroying `d`):**
   - `XEN_DOMCTL_destroydomain` -> `domain_kill(d)` (`xen/common/domain.c:1307-1332`) — pauses `d`, sets `d->is_dying = DOMDYING_dying` (`1320`), runs `domain_teardown(d)` (`1327`), and calls `evtchn_destroy(d)` (`1330`) before `d` is removed from the domain hash table (`put_domain(d)` at `1348`).
   - `evtchn_destroy(d)` (`xen/common/event_channel.c:1658-1691`) — closes all event channels (`1668-1682`), reducing `d->active_evtchns` and `d->xen_evtchns` to `0`, calls `clear_global_virq_handlers(d)` (`1686`), and calls `evtchn_fifo_destroy(d)` at line `1688` **without holding `write_lock(&d->event_lock)`**.

### What the attacker controls, what goes wrong, and quoted code
The HVM guest controls activating FIFO event channels (`EVTCHNOP_init_control`) and expanding `d->evtchn_fifo->event_array[]` up to `EVTCHN_FIFO_MAX_EVENT_ARRAY_PAGES` (128 pages), enlarging the duration of `evtchn_fifo_destroy(d)`. The stub domain controls invoking `EVTCHNOP_reset` on `d->domain_id` while `d` is paused (`d->controller_pause_count > 0`) and being destroyed.

`xen/common/event_channel.c:1658-1691` (`evtchn_destroy`):
```c
int evtchn_destroy(struct domain *d)
{
    unsigned int i;

    /* After this kind-of-barrier no new event-channel allocations can occur. */
    BUG_ON(!d->is_dying);
    read_lock(&d->event_lock);
    read_unlock(&d->event_lock);

    /* Close all existing event channels. */
    for ( i = d->valid_evtchns; --i; )
    {
        evtchn_close(d, i, 0);
        ...
    }

    ASSERT(!d->active_evtchns);

    clear_global_virq_handlers(d);

    evtchn_fifo_destroy(d);

    return 0;
}
```

`xen/common/event_channel.c:1458-1474` (`do_event_channel_op`) and `1281-1335` (`evtchn_reset`):
```c
    case EVTCHNOP_reset:
    case EVTCHNOP_reset_cont: {
        struct evtchn_reset reset;
        struct domain *d;

        if ( copy_from_guest(&reset, arg, 1) != 0 )
            return -EFAULT;

        d = rcu_lock_domain_by_any_id(reset.dom);
        if ( d == NULL )
            return -ESRCH;

        rc = xsm_evtchn_reset(XSM_TARGET, current->domain, d);
        if ( !rc )
            rc = evtchn_reset(d, cmd == EVTCHNOP_reset_cont);

        rcu_unlock_domain(d);
```
```c
int evtchn_reset(struct domain *d, bool resuming)
{
    ...
    if ( d != current->domain && !d->controller_pause_count )
        return -EINVAL;
    ...
    write_lock(&d->event_lock);

    d->next_evtchn = 0;

    if ( d->active_evtchns > d->xen_evtchns )
        rc = -EAGAIN;
    else if ( d->evtchn_fifo )
    {
        /* Switching back to 2-level ABI. */
        evtchn_fifo_destroy(d);
        evtchn_2l_init(d);
    }

    write_unlock(&d->event_lock);
```

`xen/common/event_fifo.c:511-544,705-712` (`evtchn_fifo_destroy`):
```c
static void cleanup_control_block(struct vcpu *v)
{
    if ( !v->evtchn_fifo )
        return;

    unmap_guest_page(v->evtchn_fifo->control_block);
    xfree(v->evtchn_fifo);
    v->evtchn_fifo = NULL;
}

static void cleanup_event_array(struct domain *d)
{
    unsigned int i;

    if ( !d->evtchn_fifo )
        return;

    for ( i = 0; i < EVTCHN_FIFO_MAX_EVENT_ARRAY_PAGES; i++ )
        unmap_guest_page(d->evtchn_fifo->event_array[i]);
    xfree(d->evtchn_fifo);
    d->evtchn_fifo = NULL;
}
```

Because `evtchn_destroy()` calls `evtchn_fifo_destroy(d)` without `write_lock(&d->event_lock)`, `evtchn_reset()` (which acquires `write_lock(&d->event_lock)`) can enter `evtchn_fifo_destroy(d)` concurrently on another pCPU while `v->evtchn_fifo` and `d->evtchn_fifo` are still non-NULL and `d->evtchn_fifo->event_array[i]` slots are never cleared before freeing.

Consequences:
- **Double `unmap_guest_page()` on the same vmap VA** (`shown`): both CPUs pass the same `v->evtchn_fifo->control_block` and `d->evtchn_fifo->event_array[i]` pointers into `unmap_guest_page()` (`xen/common/event_fifo.c:446-458`), which calls `domain_page_map_to_mfn(virt)`, `unmap_domain_page_global(virt)`, and `put_page_and_type(page)`.
- **Double `put_page_and_type()` or invalid-MFN `mfn_to_page()` dereference** (`shown`): if both CPUs translate `virt` before unmapping, both drop a page and `PGT_writable_page` type reference (refcount/type-count underflow); if one CPU unmaps first, the second CPU reads `INVALID_MFN` (or a reused mapping) from `vmap_to_mfn()` and passes it to `mfn_to_page()` / `put_page_and_type()` and `vunmap()`.
- **Double `xfree()` and use-after-free on `v->evtchn_fifo` and `d->evtchn_fifo`** (`shown`): both CPUs call `xfree(v->evtchn_fifo)` (`event_fifo.c:517`) and `xfree(d->evtchn_fifo)` (`event_fifo.c:542`), and one CPU can continue indexing `d->evtchn_fifo->event_array[i]` after the other CPU frees `d->evtchn_fifo`.
- **Host crash or Xen heap memory corruption** (`inferred`): double `xfree()`, double `vunmap()` / `put_page_and_type()` underflow, or `mfn_to_page(INVALID_MFN)` dereference crashes Xen or corrupts Xen heap/page-accounting state.

### Preconditions under Qubes defaults and open questions
- Target domain `d` is an HVM domain with a PV64 stub domain (`stubdom->target == d`), `CONFIG_EVTCHN_FIFO=y` (default), `CONFIG_XSM=n` (default dummy policy), and FIFO event channels initialized by `d` (default in Linux HVM guests).
- `d->controller_pause_count > 0` when `domain_kill(d)` reaches `evtchn_destroy(d)` — true whenever `libxl__destroy_domid()` runs `xc_domain_pause(d)` (`tools/libs/light/libxl_domain.c:1274`) or the domain was paused via `qvm-pause` / `xl pause`.
- **Critical precondition / open question:** The stub domain must still be unpaused and executing when `domain_kill(d)` runs `evtchn_destroy(d)`. In standard `libxl__domain_destroy()` (`tools/libs/light/libxl_domain.c:1139-1159,1227-1278`), `libxl__destroy_domid(egc, &dds->stubdom)` runs before `libxl__destroy_domid(egc, &dds->domain)` and synchronously invokes `xc_domain_pause(stubdomid)` (for PV stubdoms, `do_pci_remove()` in `libxl_pci.c:1896-1909` completes synchronously), unless `libxl__device_pci_destroy_all()` on the stubdom fails with `rc != 0` and jumps to `out:` at `libxl_domain.c:1269` before `xc_domain_pause(stubdomid)`. Additionally, `qubes-core-libvirt` patch `0006-libxl-pause-also-stubdomain-if-any-while-pausing-a-d.patch` pauses the stubdom during `virDomainSuspend()`. We could not establish a normal, error-free Qubes `virDomainDestroy` path that leaves the stubdom unpaused while `xc_domain_destroy(d)` executes; direct `xc_domain_destroy(d)` or a stubdom PCI-removal failure path in `libxl` would satisfy it.

### Decisive observation for a lab test
In a two-domain test (HVM domain `d` with FIFO event channels and expanded event array + associated stubdom with `target == d`), pause `d` (`controller_pause_count = 1`) while keeping the stubdom unpaused, have the stubdom issue repeated `EVTCHNOP_reset` calls for `d->domain_id` while dom0 invokes `xc_domain_destroy(d)`. Observe Xen console/crash output for a hypervisor panic/page-fault in `unmap_guest_page()` / `vunmap()` / `put_page_and_type()`, a double-free fault in `xfree()` from `cleanup_control_block()` / `cleanup_event_array()`, or a page refcount/type-count `BUG_ON` during concurrent `evtchn_destroy()` and `evtchn_reset()`. After adding `write_lock(&d->event_lock)` around `evtchn_fifo_destroy(d)` in `evtchn_destroy()` (and/or rejecting `d->is_dying` in `evtchn_reset()`), repeated runs should complete cleanly with zero hypervisor errors or leaked pages.

### Duplicate search
- **Newest upstream Xen (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`):**
  - `git log -L :evtchn_destroy:xen/common/event_channel.c` shows the last commit touching `evtchn_destroy()` was `9875c69c4b` ("evtchn: convert domain event lock to an r/w one"); at HEAD (`xen/common/event_channel.c:1710-1743`), line 1740 still calls `evtchn_fifo_destroy(d)` without holding `d->event_lock`.
  - `git log -L :evtchn_reset:xen/common/event_channel.c` shows the last commit was `31fb44f8c0` (`evtchn_2l_init` -> `evtchn_preinit`); `evtchn_reset()` still does not check `d->is_dying`.
  - Not fixed upstream.
- **`xsa-history.tsv`:** XSA-343 (`e045199c7c`, `8d385b247b`) addressed `evtchn_reset()` races and placed `evtchn_fifo_destroy(d)` under `write_lock(&d->event_lock)` in `evtchn_reset()`, and XSA-344 (`8fe7b5f9960f`, `2785b2a9e0`) added preemption to `evtchn_destroy()` and `evtchn_reset()`, but neither serialized `evtchn_destroy()`'s `evtchn_fifo_destroy(d)` call with `d->event_lock` nor rejected `d->is_dying` in `evtchn_reset()`.
- **Tracker grep (`/srv/qubes-lab/tracker`):** No prior finding or advisory reports this race. Earlier lane notes (`work/EXP-U67/covered-clean.md:57`, `work/XFC-0002/LEDGER.tsv:41`, `work/XF44-0017/FINDINGS.md:101`) audited `evtchn_reset()` / `event_fifo.c` and assumed `evtchn_fifo_destroy()` was always protected by `d->event_lock`.

### Comparison with `r43`
Identical code exists in `r43` (`Xen 4.19.6-9`):
- `r43/xen/common/event_channel.c:1205-1258` (`evtchn_reset()`, no `d->is_dying` check, calls `evtchn_fifo_destroy(d)` under `write_lock(&d->event_lock)` at line `1251`)
- `r43/xen/common/event_channel.c:1381-1403` (`do_event_channel_op()` `EVTCHNOP_reset`, uses `rcu_lock_domain_by_any_id()` and `xsm_evtchn_reset(XSM_TARGET)`)
- `r43/xen/common/event_channel.c:1583-1616` (`evtchn_destroy()`, calls `evtchn_fifo_destroy(d)` unlocked at line `1613`).

### Variants checked
- `xenidx.py similar r44:xen/common/event_channel.c:evtchn_destroy -k 15`:
  - `xen/common/event_channel.c:evtchn_reset` (`1281-1335`): partner function in this exact race (holds `write_lock(&d->event_lock)` around `evtchn_fifo_destroy()`, missing `d->is_dying` check).
  - `xen/common/event_fifo.c:evtchn_fifo_destroy` (`705-712`) and `cleanup_event_array` (`533-544`): non-reentrant, does not acquire `d->event_lock`, leaves `event_array[i]` uncleared during unmaps and clears `d->evtchn_fifo` only after `xfree()`.
  - `xen/common/event_channel.c:evtchn_destroy_final` (`1694-1713`): runs after RCU grace period at `refcnt == 0`; no race.
  - `xen/common/vm_event.c:vm_event_disable` (`184-224`) / `vm_event_cleanup` (`565-593`): `vm_event_disable` takes `spin_lock(&ved->lock)` internally and `vm_event_op` is dom0-only under `domctl_lock`; no equivalent stubdom race.
- `xenidx.py query --tree r44 "domain destroy teardown frees per-domain structure without holding the lock used by reset hypercall" -k 15`:
  - `xen/common/domain.c:domain_kill` (`1307-1356`) and `domain_teardown` (`658-742`): serialized with `domain_soft_reset` by `domctl_lock`, but not with `do_event_channel_op(EVTCHNOP_reset)`.
  - `xen/arch/x86/hvm/hvm.c:hvm_domain_destroy` (`767-800`): called from `complete_domain_destroy()` after RCU grace period at `refcnt == 0` (or `domain_create()` error path); no concurrent hypercall race.
  - `xen/common/event_fifo.c:evtchn_fifo_init_control` (`572-649`, checked via callers of `evtchn_fifo_destroy`): holds `write_lock(&d->event_lock)` around `evtchn_fifo_destroy()` at `646` and operates only on `current->domain`.

### Optional features, modes, and Qubes defaults
- `CONFIG_EVTCHN_FIFO`: defaults to `y` in `xen/common/Kconfig:46-48` and is enabled in Qubes `r44`/`r43` (`event_fifo.o` built). Guest activates FIFO ABI at runtime via `EVTCHNOP_init_control` (guest-controlled; Linux HVM kernels enable it by default).
- `CONFIG_XSM`: disabled in Qubes `xen/.config` (`# CONFIG_XSM is not set`), so `xen/include/xsm/dummy.h` applies (`XSM_TARGET` allows `src->target == target`, i.e., stub domain). Guest cannot change it.
- HVM stub domain: Qubes default for HVM qubes (`sys-net`, `sys-usb`, HVM AppVMs) via `qubes-core-libvirt` (`0003-libxl-Stubdom-emulator-type.patch`, `0008-libxl-add-linux-stubdom-support.patch`). Guest cannot change it.
- `d->controller_pause_count > 0` during teardown: set by `libxl__destroy_domid()` via `xc_domain_pause()` (`tools/libs/light/libxl_domain.c:1274`) before `xc_domain_destroy()`. Guest cannot change it directly.
- Unpaused stub domain during `xc_domain_destroy(d)`: in normal `libxl__domain_destroy()` (`libxl_domain.c:1144-1159,1274`), `stubdom` is paused before `d` is destroyed unless `libxl__device_pci_destroy_all()` on `stubdom` fails (`libxl_domain.c:1269`) or `xc_domain_destroy(d)` is called directly; guest cannot directly bypass `xc_domain_pause(stubdom)` on the normal path (`unknown` whether any Qubes-specific teardown race or error path lets a compromised stubdom trigger a PCI-removal error before `xc_domain_pause(stubdom)`).

### Ratings
- `defect: high` — `evtchn_destroy()` at `xen/common/event_channel.c:1688` is the only caller of `evtchn_fifo_destroy(d)` in Xen that fails to hold `write_lock(&d->event_lock)`, while `do_event_channel_op(EVTCHNOP_reset)` / `evtchn_reset()` allows a stub domain (`XSM_TARGET` -> `XSM_DM_PRIV`) to invoke `evtchn_fifo_destroy(d)` on a dying domain (`d->is_dying == DOMDYING_dying`), directly causing concurrent double-unmap, double `put_page_and_type()`, and double `xfree()` in Xen.
- `trigger under Qubes defaults: low` — Although all hypervisor-side preconditions (`CONFIG_EVTCHN_FIFO=y`, `CONFIG_XSM=n`, HVM stubdom, `d->controller_pause_count > 0` during `libxl__destroy_domid()`) hold by default, `libxl__domain_destroy()` normally pauses the stubdom synchronously before invoking `xc_domain_destroy(d)`, so triggering requires an error path skipping `xc_domain_pause(stubdom)` or an independent `xc_domain_destroy(d)` while the stubdom is still running.
