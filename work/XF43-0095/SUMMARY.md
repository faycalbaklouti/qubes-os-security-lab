# Summary — XF43-0095 (Chunk X43-0095)

- **Chunk:** `X43-0095` | tree `r43` | class `D0` | 1,203 lines | 30 functions (`xen/drivers/cpufreq/cpufreq.c:1-716`, `xen/drivers/cpufreq/utility.c:1-487`)
- **Model used (from session transcript):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, all assistant turns, no refusal fallback)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0095 LEDGER.tsv` -> `OK X43-0095 rows=30`

## Counts

| Metric | Count |
|---|---:|
| Total functions | 30 |
| `unreachable` | 22 |
| `lead` (`code-note`, dom0-only memory-safety defects) | 8 |
| `clean` | 0 |
| `not-built` | 0 |
| Class changes (moved to `G`) | 0 |
| Distinct leads in `FINDINGS.md` | 6 (all `code-note`, 0 security) |

## Leads Summary (All `code-note`, Dom0 / Firmware Only)

| Lead ID | Location | Summary | Defect | Trigger under Qubes defaults | Upstream (`119f9b8f47`) / `r44` |
|---|---|---|---|---|---|
| `X43-0095-01` | `cpufreq.c:561` | `set_px_pminfo` stores unvalidated `platform_limit` -> OOB heap read in `acpi_cpufreq_verify`/`powernow_cpufreq_verify` | high | low | still present |
| `X43-0095-02` | `utility.c:116` | 32-bit `count * count` overflow in `cpufreq_statistic_init` -> `ZERO_BLOCK_PTR` crash / heap OOB write in `cpufreq_statistic_reset`/`update` | high | low | fixed in `09c316130b` (not backported to `r43`) |
| `X43-0095-03` | `utility.c:80` | Unchecked `from`/`to`/`state` indices in `cpufreq_statistic_update`/`cpufreq_residency_update` -> heap OOB write via `powernow` `control&7` or mismatched `_PSD` `state_count` | high | medium | still present (`pmstat.c:66,90,94`) |
| `X43-0095-04` | `cpufreq.c:309` | Shared-policy `err2` in `cpufreq_add_cpu` leaves `policy->governor == NULL` -> NULL dereference in `__cpufreq_set_policy` | medium | low | still present |
| `X43-0095-05` | `cpufreq.c:404` | Unsynchronized `cpufreq_del_cpu` teardown during `CPU_DOWN_PREPARE` and free-before-NULL in `cpufreq_add_cpu:284` -> UAF on `cpufreq_cpu_policy` | high | low | still present |
| `X43-0095-06` | `utility.c:96` | `cpufreq_statistic_init` calls `spin_lock_init` on a live per-CPU spinlock while CPU is online | medium | low | still present (`pmstat.c:106`) |

## Step / Model Record

- Input inspection, caller/XSM class verification, per-function audit (30/30 functions), upstream/tracker duplicate search, and report writing: `ai-gateway/gemini/gemini-4-neon` (`xhigh`).
