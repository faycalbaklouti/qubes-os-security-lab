# Summary — XF43-0010 (Chunk X43-0010)

- **Chunk:** `X43-0010` (`r43`, class `G`, `xen/common/domain.c:1-1470`, 1470 lines)
- **Functions reviewed:** 47
- **Clean:** 28
- **Lead:** 0
- **Unreachable:** 19
- **Not-built:** 0
- **Leads by confidence:** none (0 leads)
- **Ledger check:** `OK X43-0010 rows=47`

## `scope.tsv` Reachability Check

`scope.tsv` classifies `xen/common/domain.c` as `G` with the generic G01 note referencing `vcpu_op`, `sched_op`, `physdev_op`, `xen_version`, `multicall`, the `XSM_DM_PRIV` domctl subset, and guest-memory copy helpers. The class `G` is accurate for `xen/common/domain.c:1-1470`, because untrusted guests and stub domains reach the `domid` RCU lookup helpers (`domid_to_domain`, `rcu_lock_domain_by_*`), shutdown/deferral paths (`domain_shutdown`, `__domain_crash`, `vcpu_{start,end}_shutdown_deferral`, `vcpu_check_shutdown`, `__domain_finalise_shutdown`), and pause/unpause/teardown helpers (`vcpu_{pause,pause_nosync,unpause}`, `domain_{pause,pause_nosync,unpause}`, `domain_destroy`). However, the `vcpu_op` and guest-memory copy portions of the `scope.tsv` note apply to lines 1471-2223 (outside this chunk), and none of the stubdom-accessible `XSM_DM_PRIV` domctls call the domctl lifecycle/pause helpers in lines 1-1470 (those require dom0 `XSM_PRIV`); stub domains instead reach lines 1-1470 through `dm_op`, `SCHEDOP_remote_shutdown`, `XENMEM_access_op`, and `HVMOP_set_param`.

## Model Record

- Inspection, sequential per-function review, bug-class checklist pass, and verification: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no fallback switches).
