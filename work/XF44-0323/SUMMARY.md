# Summary: XF44-0323

Chunk: `X44-0323` (`r44`, class `G`, `xen/arch/x86/cpu/common.c:1-923` and `xen/arch/x86/cpu/hygon.c:1-98`).

## Counts
- Functions audited: 24 (22 in `xen/arch/x86/cpu/common.c`, 2 in `xen/arch/x86/cpu/hygon.c`)
- `clean`: 3 (`set_cpuid_faulting`, `ctxt_switch_levelling`, `x86_match_cpu`)
- `lead`: 0
- `unreachable`: 21 (19 in `xen/arch/x86/cpu/common.c`, 2 in `xen/arch/x86/cpu/hygon.c`)
- `not-built`: 0

## Leads by confidence
- High: 0
- Medium: 0
- Low: 0

## Reachability verification (`scope.tsv`)
- `xen/arch/x86/cpu/common.c` (class `G`): `scope.tsv` is accurate on the guest-reachable surface (`ctxt_switch_levelling()` and `set_cpuid_faulting()` via `guest_wrmsr()` on `MSR_INTEL_MISC_FEATURES_ENABLES`, PV CR4 writes in `pv/emul-priv-op.c`, and `context_switch()`). Two minor clarifications on the remaining functions: `x86_match_cpu()` also runs once post-boot from `errata_c6_workaround()` in the idle loop (`acpi/cpu_idle.c:651-652`) using static kernel tables only, and `identify_cpu()` / `setup_doitm()` / `reset_cpuinfo()` / `cpu_init()` / `cpu_uninit()` / `print_cpu_info()` also execute on dom0-triggered CPU hotplug and S3 resume (`recheck_cpu_features()`), not only at boot. None of those take guest input or are guest-triggerable.
- `xen/arch/x86/cpu/hygon.c` (class `BOOT`): `scope.tsv` is accurate; `init_hygon()` and `hygon_get_topology()` run only via `actual_cpu.c_init` from `identify_cpu()` during boot, AP bringup, dom0 CPU hotplug, and S3 resume.

## Validation
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0323 /srv/lanes/XF44-0323/LEDGER.tsv` -> `OK X44-0323 rows=24`
- `LEDGER.times` recorded 24 monotonic UTC timestamps as each function was audited in source order.
- Compared `r44` against `r43`: `set_cpuid_faulting()` and `ctxt_switch_levelling()` are identical; `hygon.c` differs only in field/feature renames (`c->x86` -> `c->family`, `X86_FEATURE_ARAT` -> `X86_FEATURE_XEN_ARAT`).

## Models used (from session transcript)
- Source reading, function ledger, bug-class sweep, XSA/upstream/r43 comparison, and summary: `ai-gateway/gemini/gemini-4-neon` (all turns; no refusal fallbacks).
