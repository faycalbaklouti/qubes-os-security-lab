# Bug-Class Checklist — Chunk X44-0299 (`xen/common/vm_event.c:1-825`, tree `r44`)

Full checklist pass (items `a` through `l` of `XEN-FINDER.template.md` METHOD step 4) covering the two functions reclassified to `G` (`vm_event_check_ring` and `vm_event_domctl`) and all remaining 22 functions in `xen/common/vm_event.c`.

- **a. Sizes, counts, and indices from a guest:**
  - `vm_event_domctl` (`595-603`, G-class `XEN_VM_EVENT_GET_VERSION`): reads `vec->op`, writes constant `VM_EVENT_INTERFACE_VERSION` (`0x7`) to `vec->u.version`; no guest-controlled size, count, or array index.
  - `vm_event_check_ring` (`513-516`, G-class via stubdom `mem_access_memop`): null-checks `ved` and returns `ved->ring_page != NULL`; no size, count, or index arithmetic.
  - Dom0-only paths: `vm_event_wake_blocked` (`136-140`) bounds loop by `d->max_vcpus` (`j < d->max_vcpus`, avoiding `% 0` when `max_vcpus == 0`) and checks `!v`. `vm_event_resume` (`386`) validates `rsp.vcpu_id` via `domain_vcpu(d, rsp.vcpu_id)`. `vm_event_enable` (`53`) indexes `d->arch.hvm.params[param]` with compile-time constants (`27`/`28`/`29` < `HVM_NR_PARAMS`), but omits `is_hvm_domain(d)` -> **LEAD `X44-0299-01`** (`code-note`). In `vm_event_get_response` (`326`) / `vm_event_ring_available` (`110-115`), `RING_HAS_UNCONSUMED_RESPONSES(front_ring)` checks `(sring->rsp_prod - front_ring->rsp_cons) != 0` without checking `rsp_prod` against `req_prod_pvt` or `RING_RESPONSE_PROD_OVERFLOW`; if the ring consumer (dom0 under Qubes defaults; helper domain under Flask XSM) advances `sring->rsp_prod` past `req_prod_pvt`, `RING_FREE_REQUESTS` (`nr_ents - (req_prod_pvt - rsp_cons)`, `nr_ents == 8`) wraps in `uint32_t`, breaking slot capacity and triggering `BUG_ON(avail_req < 0)` once `avail_req` goes negative.

- **b. Speculative indexing (`array_index_nospec` / `evaluate_nospec`):**
  - Neither `vm_event_check_ring` nor `vm_event_domctl`'s G-class path indexes an array using a guest value.
  - `vm_event_resume` (`386`) uses `domain_vcpu(d, rsp.vcpu_id)`, which applies `array_index_nospec`.

- **c. Guest memory double-fetch, private copy, unchecked guest handles:**
  - `vm_event_domctl` receives kernel stack copy `&op->u.vm_event_op` copied once by `do_domctl()` (`xen/common/domctl.c:321`); no direct guest-handle access inside `xen/common/vm_event.c`.
  - `vm_event_get_response` (`330`) copies the shared ring entry into local stack `rsp` via `memcpy` under `ved->lock` before `vm_event_resume` parses it. `xc_vm_event_enable` (`tools/libs/ctrl/xc_vm_event.c:137`) removes `ring_pfn` from the guest's physmap via `xc_domain_decrease_reservation_exact` while the guest is paused; `prepare_ring_for_helper` itself does not remove it from the guest P2M.

- **d. Locking, lock order, RCU, teardown races, use-after-free:**
  - **Found `LEAD X44-0299-02` (`code-note`):** `evtchn_send()` (`xen/common/event_channel.c:875-885`) drops `evtchn_read_unlock(lchn)` before calling `monitor_notification()` (`vm_event.c:551-554`) -> `vm_event_resume()` (`357-454`) -> `vm_event_get_response()` (`314-347`), holding only `rcu_lock_domain(rd)`. Concurrently, `vm_event_disable()` (`184-224`, called from `XEN_VM_EVENT_DISABLE` or `domain_kill` -> `vm_event_cleanup`) holds `domctl_lock` and `domain_pause(d)` (which does not pause dom0/helper vCPUs), calls `free_xen_event_channel()` (succeeds immediately because `evtchn_send` already dropped `lchn->lock`), unmaps `ved->ring_page` via `destroy_ring_for_helper()` (`213`), frees `v->arch.vm_event` via `vm_event_cleanup_domain()` (`215`), unlocks `ved->lock`, and synchronously calls `xfree(ved)` (`220`) before `*p_ved = NULL` (`221`) with no RCU wait. This causes heap UAF read/write on `ved` and `ved->lock`, an unmapped VMAP dereference of `front_ring->sring->rsp_prod` in `vm_event_get_response()` (`326`, which never re-checks `ved->ring_page` under `ved->lock`), and heap UAF write / NULL-pointer dereference on `v->arch.vm_event` in `vm_event_resume()` (`417-449`).
  - The same synchronous `xfree(ved)` before `*p_ved = NULL` (`220-221`) also causes the stubdom-reachable UAF read on `vm_event_check_ring(d->vm_event_monitor)` from `mem_access_memop()` (`xen/common/mem_access.c:55`, already tracked in `XF44-0131` as `X44-0131-02`).
  - Checked `vm_event_cleanup()` (`565-593`) during `domain_kill()`: `domain_pause(d)` is held and `d->is_dying` is `DOMDYING_dead`, so vCPUs woken from `ved->wq` by `destroy_waitqueue_head()` remain paused permanently and never resume into `vm_event_wait_slot()`.
  - Checked lock order between `ved->lock` and `event_lock`/`chn->lock`: `vm_event_put_request()` releases `ved->lock` (`309`) before `notify_via_xen_event_channel()` (`311`), and `evtchn_send()` releases `lchn` before `monitor_notification()`, so no AB-BA deadlock.
  - Checked `vm_event_enable()` (`53`): accesses `d->arch.hvm.params[param]` on a PV domain (`d->arch.hvm` unions with `d->arch.pv`, `params == NULL`) -> **LEAD `X44-0299-01`** (`code-note`).

- **e. Reference counts and resource leaks:**
  - `prepare_ring_for_helper()` (`get_page_from_gfn` + `get_page_type(PGT_writable_page)` + `__map_domain_page_global`) is paired with `destroy_ring_for_helper()` (`unmap_domain_page_global` + `put_page_and_type`) in both `vm_event_enable()` error path (`102`) and `vm_event_disable()` (`213`).
  - `destroy_waitqueue_head()` in `vm_event_cleanup()` (`583`) drains `ved->wq` via `wake_up_nr()`, releasing `put_domain()` references taken by `prepare_to_wait()`.
  - Dom0-only resource leak noted (non-memory-corruption): `arch_monitor_init_domain(d)` (`vm_event.c:702`) allocates `d->arch.monitor.msr_bitmap` (`2 * sizeof(struct monitor_msr_bitmap)` = 6 KiB), which is freed only by `arch_monitor_cleanup_domain(d)` (`vm_event.c:715`). Neither `vm_event_domctl` on `vm_event_enable()` error (`705-708`), nor `vm_event_cleanup()` (`581-585`), nor `arch_domain_destroy()` / `hvm_domain_destroy()` frees it, permanently leaking 6 KiB per affected domain.

- **f. Error paths leaving state half-updated:**
  - `vm_event_domctl()` (`714-715`): calls `arch_monitor_cleanup_domain(d)` unconditionally even if `vm_event_disable()` returns `-EBUSY` (`!list_empty(&ved->wq.list)`), wiping `d->arch.monitor` and freeing `msr_bitmap` (zeroing it under `domain_pause`, so no UAF) while the monitor ring remains enabled.
  - `vm_event_enable()` (`76-105`): if `prepare_ring_for_helper()` or `alloc_unbound_xen_event_channel()` fails, `err:` does not call `vm_event_cleanup_domain(d)`, leaving `v->arch.vm_event` allocated (so `vm_event_is_enabled(v)` stays `true` with no ring until `arch_vcpu_destroy()`).
  - `vm_event_domctl()` (`702-708`): if `vm_event_enable()` fails, `arch_monitor_init_domain(d)` is not rolled back.

- **g. Hypercall continuations and preemption:**
  - `vm_event_domctl` `XEN_VM_EVENT_GET_VERSION` (G-class) is O(1) with no loop.
  - `vm_event_resume()` (`375`) drains `while ( vm_event_get_response(d, ved, &rsp) )` with no iteration limit or preemption check (dom0-only under Qubes defaults; unbounded up to 2^32 iterations if the ring consumer continuously advances `sring->rsp_prod`).

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`:**
  - `BUG_ON(avail_req < 0)` (`115`), `ASSERT(free_req > 0)` (`287`), `ASSERT(d != current->domain)` (`369`), `ASSERT_UNREACHABLE()` (`409` under `CONFIG_MEM_SHARING`, `608`), `ASSERT(v == current)` (`786`).
  - None are reachable by an unprivileged guest under Qubes defaults: `vm_event.c:608` (`d == NULL`) is unreachable because `do_domctl()` (`domctl.c:521-524`) rejects `!d` with `-ESRCH` before `xsm_domctl()`.

- **i. Uninitialized data copied to a guest:**
  - `XEN_VM_EVENT_GET_VERSION` (`vm_event.c:599-603`) sets `vec->u.version = VM_EVENT_INTERFACE_VERSION` inside `curop`, which `do_domctl()` (`domctl.c:321`) initialized completely from `copy_from_guest(op, u_domctl, 1)` before `__copy_to_guest(u_domctl, op, 1)`. No uninitialized Xen stack bytes leak.

- **j. 32-bit compat, PV vs HVM vs PVH, other vCPUs:**
  - `do_domctl` uses the native `xen_domctl_t` ABI for all x86 callers.
  - PV vs HVM mismatch: `XEN_DOMCTL_VM_EVENT_OP_MONITOR` / `XEN_VM_EVENT_ENABLE` (`700-708`) lacks `is_hvm_domain(d)` (unlike `PAGING` at `654` and `SHARING` at `746`), causing `d->arch.hvm.params[28]` NULL-pointer dereference on PV domains -> **LEAD `X44-0299-01`**.
  - Cross-vCPU concurrency: concurrent `evtchn_send` (`monitor_notification`) from dom0/helper vCPUs vs `vm_event_disable` -> **LEAD `X44-0299-02`**. Also, two concurrent `vm_event_resume` calls (`EVTCHNOP_send` + `XEN_VM_EVENT_RESUME`) are not serialized across lines `396-451` after `vm_event_get_response` unlocks `ved->lock`.

- **k. XSM:**
  - `do_domctl()` (`xen/common/domctl.c:514-525`) bypasses `xsm_domctl` for `XEN_VM_EVENT_GET_VERSION`, and `vm_event_domctl()` (`599-603`) returns `0` even when `d != NULL` (any existing `op->domain`), while `do_domctl()` (`370-372`) returns `-EPERM` for non-existent `op->domain` -> active `domid` enumeration oracle (**LEAD `X44-0299-03`**, cross-ref `XF44-0018`/`XF43-0012`/`V-017-05`).
  - `mem_access_memop()` (`xen/common/mem_access.c:50`) uses `xsm_mem_access(XSM_DM_PRIV, d)`, letting a stub domain reach `vm_event_check_ring(d->vm_event_monitor)` (`513-516`).
  - All other `vm_event_domctl` sub-ops are gated by `xsm_domctl(XSM_PRIV, d, op)` (`domctl.c:550`).

- **l. XSA history (`xsa-history.tsv`):**
  - `XSA-492` (`b4a7c17146f4`, "domctl/XSM: drop vm_event_control hook"): removed `xsm_vm_event_control`, folded `XEN_DOMCTL_vm_event_op` into `xsm_domctl(XSM_PRIV)` (`domctl.c:550`), and moved `XEN_VM_EVENT_GET_VERSION` into the pre-XSM switch (`domctl.c:514-525`). Verified `ENABLE`/`DISABLE`/`RESUME` now fail `xsm_domctl` early, but `XEN_VM_EVENT_GET_VERSION` still runs without XSM after `rcu_lock_domain_by_id(op->domain)`, leaving the active `domid` oracle open (**LEAD `X44-0299-03`**).
