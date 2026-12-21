# Summary — XF44-0006 (Chunk X44-0006)

- **Chunk:** `X44-0006` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` `9b0525df4bcc`) | class `G` | priority `G01 hypercall handlers`
- **File range:** `xen/arch/x86/domctl.c:1447-1656` (210 lines, 1 function: `arch_get_info_guest` at lines 1457-1646)

## Function Counts

| Metric | Count |
|---|---:|
| Functions | 1 |
| clean | 0 |
| lead | 0 |
| unreachable | 1 |
| not-built | 0 |

## Leads by Confidence

| Confidence | Count |
|---|---:|
| high | 0 |
| medium | 0 |
| low | 0 |

No leads found. Under Qubes OS defaults (`CONFIG_XSM` unset, `CONFIG_PV32` unset), `arch_get_info_guest()` is called solely from `do_domctl()` case `XEN_DOMCTL_getvcpucontext` (`xen/common/domctl.c:813`), which is restricted by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`, `xen/include/xsm/dummy.h:151-175`) to `is_control_domain(current->domain)` (dom0 only). Even when dom0 calls it on a guest-controlled vCPU, the caller holds the domain RCU lock and `domctl_lock`, pre-zeroes the destination buffer with `xzalloc()`, and pauses the target vCPU synchronously, and no bug class (a-l) yields a guest-triggerable defect. A non-security code-quality observation (unguarded inactive-union read of `v->arch.pv.{es,ds,fs,gs}` for HVM vCPUs at lines 1504-1507, immediately overwritten at lines 1562-1570; plus the symmetric out-of-chunk dom0-only write in `arch_set_info_guest()` at `xen/arch/x86/domain.c:1278-1281`) is noted in `CHECKLIST.md` and `FINDINGS.md`.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0006 LEDGER.tsv`: `OK X44-0006 rows=1` (exit 0).
- `LEDGER.times` recorded per-function completion timestamp (`arch_get_info_guest	2026-12-21T00:11:11Z`).

## Model Record (from session transcript)

- **Session model (all steps — metadata inspection, source review, caller and invariant tracing, DWARF/disassembly checks, 12-class checklist, duplicate/variant/r43 comparison, ledger, and reports):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in `out.jsonl`, no refusal fallback triggered).
