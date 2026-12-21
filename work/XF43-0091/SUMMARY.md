# Summary for Lane XF43-0091 (Chunk X43-0091)

- **Chunk:** `X43-0091` (`xen/drivers/acpi/pmstat.c:1-560`, tree `r43`, setup class `D0`, 8 functions, all `built=yes`, no Qubes patches, no prior XSAs)
- **Class changes:** 0 (all 8 functions verified `D0` — 7 via dom0 `do_sysctl` `XSM_PRIV`, 1 via dom0 `do_platform_op`/`compat_platform_op` `XSM_PRIV`; no guest, stubdom, driver-domain, or toolstack-relayed untrusted input reaches this file)

## Counts

- **Total functions:** 8
- **clean:** 0
- **lead:** 5 ledger rows (`do_pm_op`, `get_cpufreq_para`, `set_cpufreq_gov`, `set_cpufreq_para`, `set_cpufreq_cppc`), corresponding to **2 distinct dom0-only `code-note` memory-safety leads** in `FINDINGS.md` and **0 security leads**
- **unreachable:** 3 (`do_get_pm_info`, `read_scaling_available_governors`, `acpi_set_pdc_bits` — dom0 only, no standalone memory-safety defect)
- **not-built:** 0
- **Class changes:** 0

## Leads (All `code-note`, Dom0-Only)

| Lead ID | Location | Type | Defect Rating | Trigger Under Qubes Defaults | Summary |
|---|---|---|---|---|---|
| `X43-0091-01` | `xen/drivers/acpi/pmstat.c:467` | `code-note` (dom0 only) | `medium` | `low` | Missing `get_cpu_maps()` / cpufreq lock in `do_pm_op()` exposes `get_cpufreq_para`, `set_cpufreq_gov`, `set_cpufreq_para`, `set_cpufreq_cppc` (and `cpufreq_driver_getavg`/`cpufreq_update_turbo`) to heap UAF of `policy`, `policy->cpus`, and driver private data on concurrent `cpu_down()` -> `cpufreq_del_cpu()`, plus NULL `policy->governor` dereference on concurrent `cpufreq_add_cpu()`. Persists in `r44` and newest upstream Xen (`119f9b8f47`, `pm-op.c`). |
| `X43-0091-02` | `xen/drivers/acpi/pmstat.c:229` | `code-note` (dom0 only) | `medium` | `low` | TOCTOU heap buffer overflow on `affected_cpus[j++]` in `get_cpufreq_para()` (missing `j < op->u.get_para.cpu_num` bound check and missing cpufreq lock) when concurrent `cpufreq_add_cpu()` (via `XENPF_set_processor_pminfo` or CPU online) adds a CPU to a shared `SW_ALL`/`SW_ANY` `policy->cpus` mask. Persists in `r44` and newest upstream Xen (`119f9b8f47`, `pm-op.c`). |

## Gate Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0091 LEDGER.tsv`: `OK X43-0091 rows=8`
- `FINDINGS.md` `## LEAD` headers verified against `wave_status.py`'s `LEAD_RE`.

## Model Record (from Session Transcript)

- **Class check, source review, upstream/tracker duplicate search, ledger & internal report authoring:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript `2026-12-21T07-10-51-951Z_01a29770-582f-7a6c-8342-0265c241b61f.jsonl`; no refusal fallbacks; no subagents; no submitted code or public prose written).
