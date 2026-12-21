# Summary: XF44-0022 (Chunk X44-0022)

- **Chunk:** `X44-0022` | tree `r44` | class `G` | `xen/common/sched/core.c:1448-2943` (1,496 lines)
- **Ledger gate:** `OK X44-0022 rows=42` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0022 LEDGER.tsv`)

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 42 |
| `clean` | 22 |
| `lead` | 4 |
| `unreachable` | 16 |
| `not-built` | 0 |

## Leads by Confidence

- **High defect / High trigger (duplicate root cause with 2 newly documented caller paths):**
  - `LEAD X44-0022-01` (`xen/common/sched/core.c:1509`, also `1575/1596` and `2152/2158/2162/2187` — ledgered on `do_poll`, `domain_watchdog`, `vcpu_periodic_timer_work_locked`, `vcpu_set_periodic_timer`): guest-controlled far-future timers bypass the `2^50` ns clamp used in `do_set_timer_op()` and overflow the 64-bit left shift in `stime2tsc()` (`xen/arch/x86/time.c:1179-1199`) -> `scale_delta()` on TSC-deadline APIC hosts, causing a host pCPU `TIMER_SOFTIRQ` livelock (DoS-only). Root cause in `stime2tsc()` and the `do_poll` caller were already recorded in `/srv/qubes-lab/tracker/proofs/xenproject__xen__stime2tsc-overflow` and reported to the Xen Security Team on 16 Dec 2026 (still unfixed in `r44`, `r43`, and upstream `dev-qubes`); `domain_watchdog` (`>= 4.0 GHz`, pCPU 0) and `vcpu_set_periodic_timer` / `vcpu_periodic_timer_work_locked` (`STIME_DELTA_MAX`, `>= 2.0 GHz`, including cross-vCPU arming on blocked sibling vCPUs) were not previously documented there.

## `scope.tsv` Reachability Check

- Class `G` is accurate (`do_sched_op`/`compat_sched_op`, `do_set_timer_op`/`compat_set_timer_op`, `do_poll`, `vcpu_yield`, `domain_watchdog`, `vcpu_set_periodic_timer`, `vcpu_temporary_affinity` via `vcpu_reset`, and core scheduling/timer softirqs are guest-reachable; stub domains additionally reach `SCHEDOP_remote_shutdown` via `XSM_DM_PRIV`).
- The generic G01 note in `scope.tsv` overstates domctl reachability for this chunk: `vcpu_affinity_domctl` and `sched_adjust` are gated by `xsm_domctl(XSM_PRIV)` (`xen/common/domctl.c:550`, dom0-only), `SCHEDOP_pin_override` is gated by `is_hardware_domain()`, and the sysctl, node-affinity, and CPU-hotplug helpers (16 functions total) are dom0/boot-only or require non-default `sched-gran > 1` (`sched_wait_rendezvous_in`).

## Models Used (Verified from Session Transcript)

- Exhaustive source review, bug-class checklist, XSA history check, `r43`/upstream comparison, `xenidx.py` variant search, and deliverable drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant messages in session transcript; no refusal fallbacks occurred).
