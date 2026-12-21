# Summary — XF43-0103 (Chunk X43-0103)

- **Chunk:** `X43-0103` | tree `r43` (Xen 4.19.6 release4.3 rel 9) | class `G` | `xen/arch/x86/cpu/common.c:1-1054`
- **Model:** `ai-gateway/gemini/gemini-4-neon` (all steps: reading inputs, source audit, ledger, bug-class checklist, findings, summary)

## Counts

- **Total functions:** 24
- **clean:** 2 (`set_cpuid_faulting`, `ctxt_switch_levelling`)
- **lead:** 0
- **unreachable:** 22 (`setup_clear_cpu_cap`, `setup_force_cpu_cap`, `is_forced_cpu_cap`, `default_init`, `probe_cpuid_faulting`, `setup_doitm`, `get_model_name`, `display_cacheinfo`, `_phys_pkg_id`, `phys_pkg_id`, `early_cpu_init`, `generic_identify`, `identify_cpu`, `detect_extended_topology`, `detect_ht`, `apicid_to_socket`, `print_cpu_info`, `load_system_tables`, `skinit_enable_intr`, `cpu_init`, `cpu_uninit`, `x86_match_cpu`)
- **not-built:** 0

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

## Scope note verification (`scope.tsv`)

- `scope.tsv` accurately classifies `xen/arch/x86/cpu/common.c` as class `G` because `ctxt_switch_levelling()` and `set_cpuid_faulting()` execute on guest `MSR_INTEL_MISC_FEATURES_ENABLES` writes (`guest_wrmsr()` in `xen/arch/x86/msr.c:462`), PV CR4 writes (`write_cr()` in `xen/arch/x86/pv/emul-priv-op.c:841`), and `context_switch()` (`xen/arch/x86/domain.c:2147`).
- Minor clarification on the remaining 22 functions described in `scope.tsv` as "CPU identification at boot": `identify_cpu()`, `generic_identify()`, `setup_doitm()`, `get_model_name()`, `display_cacheinfo()`, `_phys_pkg_id()`, `phys_pkg_id()`, `detect_extended_topology()`, `detect_ht()`, `print_cpu_info()`, `load_system_tables()`, `skinit_enable_intr()`, `cpu_init()`, and `cpu_uninit()` also run on dom0-triggered host CPU hotplug/offlining and S3 suspend/resume, and `x86_match_cpu()` also runs once post-boot on the first host idle C3+ entry (`errata_c6_workaround()` in `xen/arch/x86/acpi/cpu_idle.c:666-667`). None of these 22 functions take attacker-controlled input or are triggerable by an untrusted guest, stub domain, or driver domain.

## Comparison with `r44` and verification

- `set_cpuid_faulting()` and `ctxt_switch_levelling()` are functionally identical between `r43` and `r44`. Differences between `r43` and `r44` in `common.c` are boot/init refactors (`default_init` removed, `generic_identify` folded into `identify_cpu`, `load_system_tables` moved to `traps-setup.c`, `clear_page_clzero` patching in `early_cpu_init`, `cpuinfo_x86` field renames, and `x86_match_cpu` stepping mask).
- `ledger_check.py X43-0103 LEDGER.tsv`: `OK X43-0103 rows=24`.
- `LEDGER.times` records incremental per-function UTC timestamps in source order across all 24 functions.
