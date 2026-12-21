# Summary — XF44-0286 (Chunk `X44-0286`, `xen/arch/x86/platform_hypercall.c:1-954`, tree `r44`)

## Counts

- **Functions:** 6
- **clean:** 1 (`do_platform_op`, including its 32-bit HVM compat build `compat_platform_op` compiled via `xen/arch/x86/x86_64/platform_hypercall.c`)
- **lead:** 0
- **unreachable:** 5 (`cpu_frequency_change_helper`, `msr_read_allowed`, `msr_write_allowed`, `check_resource_access`, `resource_access`)
- **not-built:** 0

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No security leads were found for the Qubes OS threat model (HVM/PVH qube, PV64 stub domain, or PCI driver domain).

## Reachability & `scope.tsv` Verification

`scope.tsv`'s reachability note for `xen/arch/x86/platform_hypercall.c` (class `G`) is accurate. Under Qubes defaults (`CONFIG_XSM` is not set, `CONFIG_PV=y`, `CONFIG_PV32` is not set, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`, `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`):
- Only `do_platform_op()` / `compat_platform_op()` lines 248-256 execute for untrusted callers: one fixed-size `copy_from_guest(op, u_xenpf_op, 1)` (136 bytes), the `interface_version != XENPF_INTERFACE_VERSION` check, and `xsm_platform_op(XSM_PRIV, op->cmd)`.
- `xsm_platform_op(XSM_PRIV, op->cmd)` compiles inline to `is_control_domain(current->domain)` (`evaluate_nospec(d->is_privileged)`), rejecting every non-dom0 domain with `-EPERM` before `xenpf_lock` or any sub-op is reached and without copying data back to the guest.
- All five helper functions (`cpu_frequency_change_helper`, `msr_read_allowed`, `msr_write_allowed`, `check_resource_access`, `resource_access`) and all sub-ops at lines 258-944 are strictly dom0-only.
- XSA-499 (`4ef45cbe3142`) is fully applied in `r44`; no deferred `xsm_*` checks remain in `platform_hypercall.c`.
- Three clear dom0-only (out-of-threat-model) bugs behind `xsm_platform_op(XSM_PRIV)` are documented in `CHECKLIST.md` and `FINDINGS.md`: the `XENPF_add_memtype` MTRR rollback bug at line 298 (already fixed upstream in commit `0fb2c55314`), the `XENPF_get_symbol` uninitialised `addr` stack leak at end-of-table (lines 898, 904, 916), and missing `cpu < 0` / `< nr_cpu_ids` checks in `XENPF_cpu_online`, `XENPF_cpu_offline`, and `XENPF_change_freq` (lines 510, 738, 766).

## Gate Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0286 /srv/lanes/XF44-0286/LEDGER.tsv` -> `OK X44-0286 rows=6` (exit 0).
- `LEDGER.times` records per-function completion timestamps in source order.

## Model Record (from session transcript)

- **Source review, caller/config verification, bug-class audit, ledger & report writing:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; all assistant messages in the session transcript ran on `ai-gateway/gemini/gemini-4-neon`, with no fallback model invoked).
- No fix code, PRs, issues, comments, or mails were written or queued.
