# Summary — XF43-0110

## Chunk
- **Chunk ID:** `X43-0110`
- **Tree:** `r43` (Xen 4.19.6 + qubes-vmm-xen `release4.3` queue rel 9)
- **Initial class:** `BOOT`
- **Scope:** `xen/arch/x86/percpu.c:1-112` (112 lines, 6 functions, all `built=yes`)

## Counts
- **Functions reviewed:** 6
  - `clean`: 0
  - `lead`: 1 (`code-note`, non-security)
  - `unreachable`: 5
  - `not-built`: 0
- **Leads:** 1 (`X43-0110-01`: `code-note`, `defect: high`, `trigger under Qubes defaults: low`; 0 security leads)
- **Class changes:** 4 (`BOOT -> D0`: `init_percpu_area`, `_free_percpu_area`, `free_percpu_area`, `cpu_percpu_callback`; 0 moved to `G`; 2 remain `BOOT`: `percpu_init_areas`, `percpu_presmp_init`)

## Key Results
- **Reachability:** No function in `xen/arch/x86/percpu.c` is reachable by an untrusted HVM/PVH qube, stub domain, or driver domain under Qubes defaults (`CONFIG_XSM` unset -> `XSM_PRIV` restricts `do_platform_op()` and `do_sysctl()` to dom0; `CONFIG_PV_SHIM` unset -> `pv_shim` is `0`). Four functions execute at runtime under dom0 physical CPU hotplug, core parking, and S3 suspend/resume (`D0`).
- **Lead `X43-0110-01` (`code-note`, `xen/arch/x86/percpu.c:77`):** `cpu_percpu_callback()` checks `if ( !park_offline_cpus && system_state != SYS_STATE_suspend )` for `CPU_UP_CANCELED`, `CPU_DEAD`, and `CPU_RESUME_FAILED`. During ACPI S3 resume (`system_state == SYS_STATE_resume != SYS_STATE_suspend`) on hosts with `!park_offline_cpus` (default on AMD/Hygon CPUs; Intel with `mce=0`), a failed AP `cpu_up()` triggers `free_percpu_area(cpu)` prematurely on `CPU_UP_CANCELED` and again on `CPU_RESUME_FAILED` (`xen/common/cpu.c:181,245`). If a subsequent `cpu_up()` triggers `rcu_barrier()` in between, `CPU_RESUME_FAILED` handlers (`cpupool_cpu_remove_forced()`, `migrate_timers_from_cpu()`, and `free_percpu_area()`) fault with `#GP` on `INVALID_PERCPU_AREA`; otherwise the second `call_rcu()` re-submits the already-queued `&per_cpu(free_info, cpu).rcu`, corrupting CPU 0's RCU callback list (orphaning `sched_res_free` / inflating `qlen`, or truncating `curlist`/`donelist` and causing UAF in `rcu_do_batch()` after freeing the pages containing `free_info.rcu`). Also present in `r44` and upstream Xen `4.23-unstable` (`HEAD 119f9b8f47`, `xen/common/percpu.c:84-89`).
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0110 LEDGER.tsv` passed (`OK X43-0110 rows=6`, exit 0).

## Models Used (from session transcript)
- **Session model:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`); no refusal fallback occurred.
  - Input inspection, reachability and class check: `ai-gateway/gemini/gemini-4-neon`
  - Line-by-line review of all 6 functions and bug-class audit: `ai-gateway/gemini/gemini-4-neon`
  - Duplicate check (`r44`, upstream Xen `119f9b8f47`, `xsa-history.tsv`, tracker) and `xenidx.py` variant search: `ai-gateway/gemini/gemini-4-neon`
  - Internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`) and `ledger_check.py` validation: `ai-gateway/gemini/gemini-4-neon`
