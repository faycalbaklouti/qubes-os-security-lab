# Summary for XF43-0091-R (Chunk X43-0091 Redo)

- **Chunk:** `X43-0091` | tree `r43` (Xen 4.19.6-9) | `xen/drivers/acpi/pmstat.c:1-560` | 8 functions
- **Class changes:** 0 (all 8 functions verified `D0`, dom0 only behind `xsm_sysctl(XSM_PRIV)` or `xsm_platform_op(XSM_PRIV)` with no guest-controlled data passed via dom0/toolstack)
- **Ledger counts (`LEDGER.tsv`):**
  - Total functions: 8
  - `clean`: 0
  - `lead`: 6 (`do_get_pm_info`, `get_cpufreq_para`, `set_cpufreq_gov`, `set_cpufreq_para`, `set_cpufreq_cppc`, `do_pm_op` - all dom0-only `code-note` memory-safety defects)
  - `unreachable`: 2 (`read_scaling_available_governors`, `acpi_set_pdc_bits` - dom0 only, no triggerable memory-safety defect in these functions)
  - `not-built`: 0
- **Leads (`FINDINGS.md`):** 4 total (0 security, 4 dom0-only `code-note` memory-safety defects):
  - `X43-0091R-01` (`pmstat.c:93`, `do_get_pm_info`, `code-note`, defect: medium, trigger under Qubes defaults: low): concurrent `cpufreq_statistic_init()` (`utility.c:96`) unconditionally runs `spin_lock_init(cpufreq_statistic_lock)` while `do_get_pm_info()` holds the lock without `get_cpu_maps()` or `xenpf_lock`, breaking mutual exclusion (UAF of `pxpt` / `pxpt->u.pt` / `pxpt->u.trans_pt` on `cpufreq_statistic_exit()`) and corrupting ticket counters (`head > tail`, permanent deadlock). Still unfixed in `r44` and upstream HEAD (`119f9b8f47`).
  - `X43-0091R-02` (`pmstat.c:139`, `do_get_pm_info`, `code-note`, defect: medium, trigger under Qubes defaults: low): `PMSTAT_reset_pxstat` -> `cpufreq_statistic_reset()` triggers a `ZERO_BLOCK_PTR` (`0x10`) wild write or multi-GiB heap OOB write when `set_px_pminfo()` supplies `state_count >= 65536` and `r43`'s `cpufreq_statistic_init()` (`utility.c:119`) overflows 32-bit `count * count`. Fixed in `r44` / upstream by `09c316130b`, not backported to `r43`.
  - `X43-0091R-03` (`pmstat.c:230`, `get_cpufreq_para`, `code-note`, defect: medium, trigger under Qubes defaults: low): unchecked `for_each_cpu(cpu, policy->cpus) affected_cpus[j++] = cpu` overflows `affected_cpus` when `cpufreq_add_cpu()` concurrently adds a sibling CPU bit to `policy->cpus` in a shared (`SW_ALL`/`SW_ANY`) frequency domain. Still unfixed in `r44` and upstream HEAD (`pm-op.c:127-128`, when `cpu_num >= freq_num`).
  - `X43-0091R-04` (`pmstat.c:466`, `do_pm_op` and `get_cpufreq_para`/`set_cpufreq_gov`/`set_cpufreq_para`/`set_cpufreq_cppc`, `code-note`, defect: medium, trigger under Qubes defaults: low): missing `get_cpu_maps()` / policy lock allows concurrent `cpu_down()` -> `cpufreq_del_cpu()` to free `policy`, `policy->cpus`, and driver private data (`hwp_drv_data`, `cpufreq_drv_data`) while in use (UAF reads, writes, and indirect governor calls). Still unfixed in `r44` and upstream HEAD (`pm-op.c`).
- **Validation:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0091 LEDGER.tsv` -> `OK X43-0091 rows=8` (exit 0).
- **Model record (from session transcript `2026-12-21T08-28-17-811Z_01a297b7-3c13-72aa-abf9-7ee54fb85f51.jsonl`):**
  - Class check, source review, upstream/r44/tracker duplicate search, variant search, ledger and notes: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns, no refusal fallbacks).
