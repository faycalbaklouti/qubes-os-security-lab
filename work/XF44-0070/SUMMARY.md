# Summary — XF44-0070 (Chunk X44-0070, tree `r44`)

## Scope
- `xen/arch/x86/include/asm/msr.h:1-160` (8 functions)
- `xen/arch/x86/include/asm/vpmu.h:1-146` (10 functions)
- `xen/arch/x86/include/asm/xstate.h:1-174` (2 functions)

## Counts
- Total functions: 20
- `clean`: 12 (`rdmsr`, `wrmsr`, `wrmsrns`, `rdmsr_safe`, `read_efer`, `vpmu_is_set`, `vpmu_are_all_set`, `vpmu_do_wrmsr`, `vpmu_do_rdmsr`, `vpmu_switch_from`, `vpmu_switch_to`, `xgetbv`)
- `lead`: 1 (`wrmsr_tsc_aux`)
- `unreachable`: 6 (`wrmsr_safe`, `write_efer`, `vpmu_set`, `vpmu_reset`, `vpmu_clear`, `xsave_area_compressed`)
- `not-built`: 1 (`vpmu_allocate_context` — `CONFIG_MEM_SHARING` disabled in `xen/.config`)

## Leads by Confidence
- Medium defect / low Qubes-default trigger (clear non-security functional bug, host-initiated S3/hotplug/boot):
  - `X44-0070-01` (`xen/arch/x86/include/asm/msr.h:149`, `wrmsr_tsc_aux`): per-CPU `tsc_aux` cache is never resynchronized with hardware `MSR_TSC_AUX` across ACPI S3 suspend/resume, AP bringup/hotplug, or boot/kexec (unlike `MSR_PKRS`, `XCR0`, `MSR_IA32_XSS`, `MSR_EFER`, and `MSR_SPEC_CTRL`). After S3 resume or AP reset, any dom0 or guest vCPU whose `v->arch.msrs->tsc_aux` matches the stale pre-reset `per_cpu(tsc_aux, cpu)` skips `wrmsrns(MSR_TSC_AUX, val)` and observes `0` via `RDTSCP`/`RDPID`. Confirmed unfixed in newest upstream `dev-qubes` (Xen 4.23-unstable) and identical in `r43`. No cross-domain secret leak or attacker-triggered breakout under Qubes defaults.

## `scope.tsv` Reachability Check
- `msr.h` (class G): reached by HVM/PVH qubes as noted, and also by PV64 stub domains via `pv/emul-priv-op.c`, `pv/domain.c`, and `domain.c` (`rdmsr`, `wrmsr` via `wrmsrl`, `wrmsrns`, `rdmsr_safe`, `read_efer`, `wrmsr_tsc_aux`); `wrmsr_safe` and `write_efer` are host/dom0-only.
- `vpmu.h` (class G): vPMU is indeed off under Qubes defaults (`opt_vpmu_enabled = 0`, `vpmu_mode = XENPMU_MODE_OFF`); HVM/PVH and PV64 guests still hit the lightweight check/dispatch wrappers (`vpmu_is_set`, `vpmu_do_wrmsr`, `vpmu_do_rdmsr`, `vpmu_switch_from`, `vpmu_switch_to`), which short-circuit, while mutators (`vpmu_set`, `vpmu_reset`, `vpmu_clear`) are unreachable and `vpmu_allocate_context` is not built.
- `xstate.h` (class G): `xgetbv` is reached by HVM/PVH guests via `hvmemul_read_xcr` -> `x86emul_read_xcr` (not PV stub domains); `xsave_area_compressed` is dom0-only (`domctl` save/restore and debug `ASSERT`s).

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0070 LEDGER.tsv`: `OK X44-0070 rows=20` (exit 0).
- `LEDGER.times` records sequential UTC timestamps across all 20 functions in source order.
- Source review only; no lab execution, no PoC/exploit code, no patches written or queued.

## Model Record (from session transcript)
- Finding / source review (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`; no refusal fallbacks occurred in this session transcript).
- Verification / duplicate / variant / `r43` comparison: `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`).
- Patch / public text / lab tests: none (source-review-only lane).
