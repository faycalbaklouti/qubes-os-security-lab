# Summary: XF44-0083 (`X44-0083`)

- Chunk: `X44-0083` (`r44`, class `G`, `xen/include/xen/lib/x86/cpu-policy.h:1-571`, 571 lines, 4 functions)
- Scope check: `scope.tsv` class `G` is accurate at the file level because `cpu_policy_xcr0_max()` is called on guest-triggered `handle_xsetbv()` paths (`xen/arch/x86/xstate.c:968`) and `struct cpu_policy` / `struct cpuid_leaf` are read in `guest_cpuid()`. The other three inline functions (`cpuid_leaf`, `cpuid_count_leaf`, `cpu_policy_xstates`) are unreachable from any untrusted qube, stub domain, or driver domain under Qubes OS defaults (host boot, CPU bringup, or `XSM_PRIV`-gated dom0 `platform_op`/`domctl`/`sysctl` only).

## Counts

| Metric | Count |
|---|---:|
| Functions | 4 |
| Clean | 1 |
| Lead | 0 |
| Unreachable | 3 |
| Not-built | 0 |

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0
- Unknown: 0

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0083 LEDGER.tsv`: `OK X44-0083 rows=4`
- `LEDGER.times`: recorded monotonically per function as each function was read (`cpuid_leaf`, `cpuid_count_leaf`, `cpu_policy_xcr0_max`, `cpu_policy_xstates`).
- Bug-class pass (`a` through `l`): documented in `CHECKLIST.md`; no leads in `FINDINGS.md`.
- Checked against `r43` (`/srv/lanes/xenwave/trees/r43/xen/include/xen/lib/x86/cpu-policy.h`), newest upstream `/srv/qubes-lab/repos/xen`, `xsa-history.tsv`, and `/srv/qubes-lab/tracker/`.

## Model Record

- Model from session transcript (`2026-12-21T01-17-35-924Z_01a2962c-eb34-7ba8-bb0d-95c8bd431513.jsonl`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), no refusal fallbacks occurred.
- Steps performed:
  - Source review, caller tracing, ledger & bug-class audit (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`).
  - No fix code or public prose written (source audit only; 0 leads).
