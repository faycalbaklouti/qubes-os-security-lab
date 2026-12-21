# Summary for Lane XF44-0307

- **Chunk:** `X44-0307` (`r44`, Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, class `D0`)
- **Files:** `xen/drivers/cpufreq/cpufreq.c:1-969` (24 functions), `xen/drivers/cpufreq/cpufreq_misc_governors.c:1-217` (9 functions)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0307 LEDGER.tsv` -> `OK X44-0307 rows=33` (`LEDGER.times` has 33 timestamped entries)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 33 |
| `clean` | 0 |
| `lead` (all `code-note`, dom0-only) | 5 |
| `unreachable` (12 boot `__init`, 16 runtime dom0-only) | 28 |
| `not-built` | 0 |
| Class changes (moved out of D0 to G) | 0 |
| Security leads | 0 |
| `code-note` memory-safety leads | 5 |

## Leads Summary (`code-note`, dom0-only)

| Lead ID | Location | Type | Defect | Trigger (Qubes defaults) | Summary |
|---|---|---|---|---|---|
| `X44-0307-01` | `xen/drivers/cpufreq/cpufreq.c:484` | `code-note` | `high` | `low` | `cpufreq_del_cpu()` skips `CPUFREQ_GOV_STOP` when removing the last CPU of a partially populated `SW_ALL`/`SW_ANY` domain, freeing `policy`/`policy->cpus`/`freq_table` while `ondemand`'s `dbs_timer` remains armed (deterministic heap UAF). |
| `X44-0307-02` | `xen/drivers/cpufreq/cpufreq.c:395` | `code-note` | `high` | `low` | `cpufreq_add_cpu()` clears `policy->governor = NULL` on a shared policy and fails to restore it on `err2`, causing a deterministic NULL pointer dereference in `cpufreq_limit_change()` or a retry of `cpufreq_add_cpu()`. |
| `X44-0307-03` | `xen/drivers/cpufreq/cpufreq.c:298` | `code-note` | `high` | `low` | Missing synchronization across `cpufreq_dom_list_head` and `per_cpu(cpufreq_cpu_policy)` between `xenpf_lock`, `sysctl_lock`, and `cpu_add_remove_lock` permits concurrent heap UAF (including in `cpufreq_limit_change()` and `write_userspace_scaling_setspeed()`), list corruption, NULL deref, and OOB `processor_pminfo[nr_cpu_ids]` read. |
| `X44-0307-04` | `xen/drivers/cpufreq/cpufreq.c:659` | `code-note` | `medium` | `low` | `set_px_pminfo()` persists unvalidated `perf->platform_limit` before bounds checking, enabling OOB heap reads of `perf->states[perf->platform_limit]` in `acpi_cpufreq_verify()` and `powernow_cpufreq_verify()` (producer root cause of `X44-0261-01` and `X44-0262-02`). |
| `X44-0307-05` | `xen/drivers/cpufreq/cpufreq.c:328` | `code-note` | `medium` | `low` | `cpufreq_add_cpu()` does not check `state_count` (or `shared_type`) consistency across CPUs sharing a `_PSD` domain, permitting heap OOB writes on per-CPU `pt`/`trans_pt` buffers in `cpufreq_statistic_update()`. |

## Models Used (from session transcript)

- **Class check, source review, variant search, duplicate check, and ledger/report generation:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript `2026-12-21T06-53-44-930Z_01a29760-ac62-7b74-86a7-aa6a80170e3c.jsonl`, no refusal fallbacks).
- No public prose, upstream patches, or judge queue items were written or submitted (internal defensive audit lane only; all findings are dom0-only `code-note` items).
