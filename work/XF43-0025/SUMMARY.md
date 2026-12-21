# XF43-0025 Summary

Chunk: `X43-0025` | Tree: `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9) | Class: `G` | File: `xen/arch/x86/include/asm/msr.h:1-438`

## Counts
- `functions`: 20
- `clean`: 18
- `lead`: 1 (`wrmsr_tsc_aux`)
- `unreachable`: 1 (`write_efer`)
- `not-built`: 0
- `ledger_check.py`: `OK X43-0025 rows=20`

## Leads by Confidence
- Medium defect / Low trigger under Qubes defaults (non-security functional bug; duplicate of `X44-0070-01` in `/srv/qubes-lab/tracker/work/XF44-0070/FINDINGS.md`, verified in `/srv/qubes-lab/tracker/work/XV-008/VERIFY.md`):
  - `X43-0025-01` (`xen/arch/x86/include/asm/msr.h:282`, `wrmsr_tsc_aux`): per-CPU cache `this_cpu(tsc_aux)` (`xen/arch/x86/msr.c:29`) is never resynchronized with hardware `MSR_TSC_AUX` across ACPI S3 suspend/resume (`acpi/power.c`, `smpboot.c`, where `percpu.c:80` keeps per-CPU areas allocated across `SYS_STATE_suspend`), non-parked physical CPU offline/online (AMD/Hygon default where `park_offline_cpus` is false), or cold boot. After S3 resume, any dom0 or guest vCPU whose `v->arch.msrs->tsc_aux` matches the stale pre-suspend `per_cpu(tsc_aux, cpu)` skips `wrmsr(MSR_TSC_AUX, val, 0)` and observes `0` via `RDTSCP`/`RDPID` while `RDMSR(MSR_TSC_AUX)` returns `val`. Confirmed identical in `r44` (`msr.h:146-158`) and unfixed in upstream `dev-qubes`. Requires dom0-initiated S3 suspend/resume or CPU hotplug; not an attacker-triggered hypervisor breakout. No PR, issue, or mail queued (non-security and duplicate of `X44-0070-01`).

## `scope.tsv` Reachability Check
- `xen/arch/x86/include/asm/msr.h` (class `G`): reached by HVM and PVH qubes as noted, and also directly by PV64 stub domains via `xen/arch/x86/pv/emul-priv-op.c`, `pv/misc-hypercalls.c`, `pv/domain.c`, and `domain.c` (`wrmsrl`, `wrmsr_safe` via legacy AMD `MSR_VIRT_SPEC_CTRL`, `rdtsc`, `rdtsc_ordered`, `__rd{fs,gs}base`, `__wr{fs,gs}base`, `{read,write}_{fs,gs}_base`, `write_gs_shadow`, `read_efer`, `wrmsr_tsc_aux`). Conversely, `write_efer` is host/dom0-only (ACPI S3 resume and boot/CPU hotplug/shutdown), and `{read,write}_{fs,gs}_base` / `__rd{fs,gs}base` / `__wr{fs,gs}base` are PV64-only plus crash-dump paths.

## Model Record
From session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF43-0025--/2026-12-21T05-10-50-953Z_01a29702-7749-7bb0-8b28-bf4440b5ca21.jsonl`):
- Source review, caller/input tracing, `LEDGER.tsv` / `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, duplicate/variant analysis, and `SUMMARY.md`: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallbacks).
