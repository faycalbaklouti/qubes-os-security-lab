# Summary: XF43-0024

Chunk: `X43-0024` | tree `r43` | class `G` | `xen/arch/x86/include/asm/hvm/vmx/vmx.h:1-680`

## Function Verdict Counts

- Total functions: 25
- `clean`: 17
- `lead`: 1
- `unreachable`: 5 (`pi_test_and_set_on` unused static inline; `vmwrite_safe` nested-VMX-only gated by `nestedhvm_enabled()`; `ept_sync_all`, `__vmxoff`, `__vmxon` host CPU bringup/teardown/S3 only)
- `not-built`: 2 (`vmx_pi_hooks_assign`, `vmx_pi_hooks_deassign` `#ifndef CONFIG_HVM` stubs at lines 607-608; `CONFIG_HVM=y` in `r43/xen/.config`)

`ledger_check.py X43-0024 LEDGER.tsv`: `OK X43-0024 rows=25`

## Leads by Confidence

### High defect / Low trigger under Qubes defaults
- `LEAD X43-0024-01` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:547`, `vpid_sync_vcpu_gva`): Missing `v->arch.hvm.n1asid.asid != 0` check before `__invvpid(INVVPID_INDIVIDUAL_ADDR/SINGLE_CONTEXT, v->arch.hvm.n1asid.asid, (u64)gva)`. When `n1asid.asid == 0` (under non-default Xen boot parameter `asid=0` with default `vpid=1`, or before a vCPU's first `vmx_vmenter_helper()` in `vmx_realmode` under `unrestricted_guest=0` or pre-Westmere Intel hardware lacking unrestricted guest), Intel hardware rejects `VPID == 0` with `VMfailValid` (error 28), hitting `BUG()` in `__invvpid()` (`vmx.h:504-506,515`) and crashing the host. Reachable by an unprivileged HVM or PVH guest kernel via `INVPCID` with an MMIO descriptor (e.g., vLAPIC `0xfee00000`) under `asid=0`, or real-mode `INVLPG` when `!vmx_unrestricted_guest(v)`. Also invalidates `n1asid.asid` instead of `nv_n2asid.asid` in nested L2 mode (`nestedhvm` off by default).
  - Duplicate check: identical code in `r44` (`vmx.h:455-477`) and newest `dev-qubes` (`vmx.h:457-479`); duplicate of existing r44 wave leads `/srv/qubes-lab/tracker/work/XF44-0069/FINDINGS.md` (`LEAD X44-0069-01`) and `X44-0060-02` (verified in `/srv/qubes-lab/tracker/work/XV-007/VERIFY.md`). No judge item queued.

## `scope.tsv` Reachability Check

`scope.tsv` class `G` is accurate: 18 built inline functions (17 `clean`, 1 `lead`) are reachable from HVM/PVH guests (and `pi_test_and_set_pir` / `pi_set_on` / `pi_test_on` / `pi_test_sn` are also reachable from PV64 stub domains via `dm_op` IRQ injection). Note that `vmx.h` is Intel VMX-only (not SVM), and 7 of its 25 functions are not guest-reachable under Qubes defaults (5 `unreachable`, 2 `not-built`).

## Model Record (from session transcript)

All steps in this session were performed exclusively by `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, no fallback models invoked):
- Source inspection and per-function ledger review (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Twelve-class bug sweep and XSA history audit (`CHECKLIST.md`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Lead verification, `r44`/upstream diff, duplicate check, and `xenidx.py` variant analysis (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Final ledger validation and lane summary (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
