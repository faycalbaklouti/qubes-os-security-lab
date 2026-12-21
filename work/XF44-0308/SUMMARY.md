# Summary — XF44-0308

## Scope

- **Chunk:** `X44-0308`
- **Tree:** `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` patch queue; compared against `r43` and upstream `/srv/qubes-lab/repos/xen` `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`, where `cpufreq_ondemand.c` is byte-identical and `utility.c` differs only by commit `05457c29c0` changing `processor_pminfo` from a static array to a pointer)
- **Files:** `xen/drivers/cpufreq/cpufreq_ondemand.c:1-405` (12 functions), `xen/drivers/cpufreq/utility.c:1-298` (7 functions); total 703 lines, 19 functions (all `built=yes`)
- **Initial class:** `D0`
- **Final class:** `D0` (`0` class changes to `G`; 17 dom0/hardware-timer/idle functions and 2 `__init` boot-only functions inside the `D0` files)

## Counts

- **Total functions:** 19
- **clean:** 0
- **lead:** 4 (0 security, 4 dom0-only memory-safety `code-note`)
- **unreachable:** 15 (13 dom0/hardware-timer/idle only, 2 boot only)
- **not-built:** 0
- **Leads filed:** 4 (`X44-0308-01` `defect: high` / `trigger: low`; `X44-0308-02`, `X44-0308-03`, `X44-0308-04` each `defect: medium` / `trigger: low`; all `code-note`, not security)
- **Class changes:** 0

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0308 LEDGER.tsv`: `OK X44-0308 rows=19` (exit code 0)
- `LEDGER.times`: 19 timestamped rows matching all 19 functions in source order
- `FINDINGS.md`: all 4 `## LEAD` headers verified against `wave_status.py`'s `LEAD_RE`

## Findings overview

All 19 functions in chunk `X44-0308` remain non-G (`D0` / boot-only): every hypercall path is gated by `xsm_sysctl(XSM_PRIV)` or `xsm_platform_op(XSM_PRIV)` (`is_control_domain(current->domain)` under Qubes' default `# CONFIG_XSM is not set`), boot parsers/initcalls run only at startup, and the internal `ondemand` timer / idle hooks operate on host time and `APERF`/`MPERF` MSRs with no guest-controlled input.

Four dom0-only memory-safety defects were identified and recorded in `FINDINGS.md` as `code-note` leads (all present in `r44`, `r43`, and upstream `4.23-dev`):

1. **`X44-0308-01` (`xen/drivers/cpufreq/cpufreq_ondemand.c:303`, `cpufreq_governor_dbs`):** `CPUFREQ_GOV_STOP` never clears `cur_policy`, leaving a dangling pointer after `cpufreq_del_cpu()` frees `policy`; on a multi-CPU `SW_ALL`/`SW_ANY` `_PSD` domain after offlining and partially re-onlining, `CPUFREQ_GOV_LIMITS` bypasses `this_dbs_info->cur_policy == NULL` and performs a deterministic use-after-free read and write on freed `policy` (and passes it to `__cpufreq_driver_target()`).
2. **`X44-0308-02` (`xen/drivers/cpufreq/cpufreq_ondemand.c:403`, `cpufreq_dbs_timer_resume`):** The `else` branch calls `set_timer(t, ...)` without the `cmpxchg(stoppable, 1, -1)` protocol added by commit `185413355f`, allowing concurrent `dbs_timer_exit()` + `dbs_timer_init()` (`init_timer()` `memset(t, 0, sizeof(*t))`) on governor toggle to cause a NULL pointer dereference in `activate_timer()` -> `list_del(&t->inactive)`.
3. **`X44-0308-03` (`xen/drivers/cpufreq/utility.c:283`, `__cpufreq_set_policy`):** Calls `__cpufreq_governor(data, CPUFREQ_GOV_LIMITS)` without checking `data->governor != NULL`, causing a deterministic hypervisor NULL pointer dereference when an earlier `cpufreq_add_cpu()` governor-start failure on a multi-CPU `SW_ALL`/`SW_ANY` domain leaves the shared `policy` alive with `policy->governor == NULL`, followed by `cpufreq_limit_change()` (`XEN_PX_PPC`) or retrying `cpufreq_add_cpu()`.
4. **`X44-0308-04` (`xen/drivers/cpufreq/utility.c:224`, `cpufreq_driver_getavg` and `__cpufreq_set_policy`):** Neither `do_pm_op()` nor `utility.c` holds `get_cpu_maps()` or a cpufreq lock while dereferencing `per_cpu(cpufreq_cpu_policy, cpu)`, racing with `cpu_down()` -> `CPU_DOWN_PREPARE` -> `cpufreq_del_cpu()` freeing `policy`, `policy->cpus`, and `freq_table` while `cpu_online(cpu)` is still true.

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0308--/2026-12-21T06-59-07-106Z_01a29765-96e2-7dee-a5d6-4a5dfde29056.jsonl`):

- **Input/scope inspection and caller/XSM tracing:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Class verification and line-by-line audit of all 19 functions:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Upstream, `r43`, `xsa-history.tsv`, tracker, and `xenidx.py` duplicate/variant checks:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Ledger, deliverables, and `ledger_check.py` verification:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Refusal fallbacks:** none
