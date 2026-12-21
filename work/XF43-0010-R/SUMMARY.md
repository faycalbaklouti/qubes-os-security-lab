# Summary: XF43-0010-R (Chunk X43-0010, `xen/common/domain.c:1-1470`, tree `r43`)

## Counts
- Functions reviewed: 47
- `clean`: 21
- `lead`: 3
- `unreachable`: 23
- `not-built`: 0
- `ledger_check.py`: `OK X43-0010 rows=47` (exit 0); `LEDGER.times` has 47 monotonic UTC entries in source order.

## Leads by confidence
1. **Medium defect / high trigger under Qubes defaults — `X43-0010R-01` (`xen/common/domain.c:927`, `get_domain_by_id`)**: XSA-492 commit `4a93d1fb4f` moved `XEN_DOMCTL_set_target` ahead of `xsm_domctl()`, so any unprivileged guest (PVH, HVM, stubdom, driver domain) calls `get_domain_by_id(op->u.set_target.target)` (`xen/common/domctl.c:513`) before `xsm_set_target(XSM_PRIV, d, e)` (`domctl.c:524`). Because neither `get_domain_by_id()` nor `get_domain()` rejects `d->is_dying != DOMDYING_alive` or `refcnt == 0`, an unprivileged guest with >=2 vCPUs (Qubes default: 2 vCPUs) can hold overlapping references on a dying/dead victim domain (or resurrect `refcnt` `0 -> 1` before `domain_destroy()` sets `DOMAIN_DESTROYED`), pinning it in `domain_list`/`domain_hash` and preventing `complete_domain_destroy()`. The same path also leaks existence (`-ESRCH`) and PV-vs-HVM/PVH type (`-EOPNOTSUPP` vs `-EPERM`) for every domid on the host, bypassing XSM and even upstream commit `a89ca7890165`. Present identically in `r43`, `r44`, and upstream 4.23-unstable.
2. **Low defect / high trigger under Qubes defaults — `X43-0010R-02` (`xen/common/domain.c:978`, `rcu_lock_remote_domain_by_id`)**: Returns `-ESRCH` for absent domids before caller XSM checks in `do_dm_op()` (`xen/arch/x86/hvm/dm.c:354`, which also checks `!is_hvm_domain(d)` returning `-EINVAL` before `xsm_dm_op()`), `acquire_resource()` (`xen/common/memory.c:1279`), and `p2m_add_foreign()` (`xen/arch/x86/mm/p2m.c:1894`). Present identically in `r43`, `r44`, and upstream 4.23-unstable; already recorded for `r44` in `work/XF44-0016/FINDINGS.md` (`X44-0016-01`).
3. **Low defect / high trigger under Qubes defaults — `X43-0010R-03` (`xen/common/domain.c:992`, `rcu_lock_live_remote_domain_by_id`)**: Returns `-ESRCH` (absent) and `-EINVAL` (`(*d)->is_dying`) before `xsm_mem_access()` in `mem_access_memop()` (`xen/common/mem_access.c:42-50`, enabled by `CONFIG_MEM_ACCESS=y` in Qubes `r43/xen/.config`), exposing remote domain existence and teardown state to any unprivileged guest. Present identically in `r43`, `r44`, and upstream 4.23-unstable; already recorded for `r44` in `work/XF44-0016/FINDINGS.md` (`X44-0016-02`) and `work/XF44-0131/FINDINGS.md`.

## `scope.tsv` reachability check
Class `G` for `r43 xen/common/domain.c` is accurate, but the `scope.tsv` reachability note understates exposure by listing only the stub-domain `XSM_DM_PRIV` domctl subset: in `r43`, any unprivileged guest (PVH, HVM, stubdom, driver domain) also reaches `rcu_lock_domain_by_id()` via `do_domctl()` (`domctl.c:370`), `get_domain_by_id()` via `do_domctl(XEN_DOMCTL_set_target)` (`domctl.c:513`), `rcu_lock_remote_domain_by_id()` via `do_dm_op()` and `acquire_resource()`, `rcu_lock_live_remote_domain_by_id()` via `mem_access_memop()`, `vcpu_start/end_shutdown_deferral()` via `ioreq`, `vcpu_pause`/`vcpu_unpause` via `vlapic`, and `domain_pause_nosync`/`domain_unpause` via `hvm_shadow_handle_cd()`.

## Models used (from session transcript)
- Source review, caller/variant/duplicate analysis, checklist, and findings: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, all assistant messages in session transcript; no refusal fallback triggered; no submitted patch/prose written).
