# Summary — XF44-0291 (Chunk X44-0291)

- **Chunk:** `X44-0291` | tree `r44` (Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | initial class `D0`
- **Files covered (632 lines, 25 functions):**
  - `xen/common/core_parking.c:1-279` (8 functions)
  - `xen/common/cpu.c:1-249` (15 functions, including 1 ctags non-function artifact `BITS_TO_LONGS`)
  - `xen/common/domid.c:1-104` (2 functions; Qubes patch `1011` touches `domid_alloc`)

## Counts

| Metric | Count | Details |
|---|---:|---|
| Total functions | 25 | Matches `chunks/X44-0291.tsv` (`ledger_check.py`: `OK X44-0291 rows=25`) |
| `clean` | 4 | `get_cpu_maps`, `put_cpu_maps`, `cpu_in_hotplug_context`, `domid_free` (all moved `D0 -> G`) |
| `lead` | 1 | `cpu_up` (`X44-0291-01`, dom0/boot-only `code-note` memory-safety defect, not security) |
| `unreachable` | 19 | 8 in `core_parking.c`, 10 in `cpu.c`, 1 in `domid.c` (`domid_alloc`) |
| `not-built` | 1 | `BITS_TO_LONGS` in `xen/common/cpu.c:13-18` (`built=no`, ctags macro artifact) |
| Class changes (`D0 -> G`) | 4 | `get_cpu_maps`, `put_cpu_maps`, `cpu_in_hotplug_context`, `domid_free` |
| Security leads (guest-reachable) | 0 | All 4 `G`-class functions audited clean across checklist items `a`–`l` |
| `code-note` leads (dom0/boot-only) | 1 | `X44-0291-01` (`defect: high`, `trigger under Qubes defaults: low`) |

## Class Changes (`D0 -> G`: 4 functions)

1. `xen/common/cpu.c:get_cpu_maps` (51–54), `put_cpu_maps` (56–59), `cpu_in_hotplug_context` (72–75): Directly reached by any untrusted HVM/PVH qube, PV64 stub domain, or driver domain via `send_IPI_mask()` (`xen/arch/x86/smp.c:93,95,103,115`) from `HVMOP_flush_tlbs`, `MMUEXT_TLB_FLUSH_MULTI`/`INVLPG_MULTI`, `EVTCHNOP_send` -> `vcpu_kick()`, and `__vmx_deliver_posted_interrupt()`. All 3 audited `clean`.
2. `xen/common/domid.c:domid_free` (83–94): Indirectly triggered (timing only) when a peer qube, stub domain, or driver domain drops the last grant/foreign/page reference to a dom0-killed dying domain (`put_page()` -> `free_domheap_page()` -> `put_domain()` -> `domain_destroy()` -> RCU `complete_domain_destroy()` -> `_domain_destroy()` -> `domid_free()`), matching `XF44-0016` and `XF44-0017`. Audited `clean`.

See `CLASS.md` for full paths and the 25-function verification table, and `CHECKLIST.md` for the `a`–`l` bug-class pass.

## Lead Summary

- **`X44-0291-01` (`xen/common/cpu.c:182`, `cpu_up`, `code-note` — dom0/boot only, not security):**
  - After `CPU_UP_PREPARE` succeeds across all notifiers, `notifier_call_chain()` (`xen/common/notifier.c:80-88`, regression from commit `98e6f19b2283`) leaves `*pcursor` (`nb`) pointing to the last `notifier_block` in `cpu_chain` instead of `NULL`. When `__cpu_up(cpu)` then fails (`cpu.c:170-172`), `CPU_UP_CANCELED` (`cpu.c:182`, `NOTIFY_REVERSE`) begins at `nb->chain.prev` and skips the last notifier completely.
  - With `watchdog` (`opt_watchdog`) enabled (making `cpu_nmi_nfb` the last entry in `cpu_chain` under default `opt_psr == 0`), `kill_timer(&per_cpu(nmi_timer, cpu))` is skipped; `timer.c` migrates the timer onto CPU 0's active/inactive timer structures, causing a hypervisor use-after-free when `percpu.c` frees the per-CPU area under `mce=0` (`!park_offline_cpus`), and in-place `memset` corruption of CPU 0's `timers.inactive` doubly-linked list on any `cpu_up(cpu)` retry even under default `park_offline_cpus == true`.
  - Identical stale-cursor pattern exists in `cpu_down()` (`cpu.c:125-145`), currently mitigated by `write_lock(&cpu_add_remove_lock)`.
  - Present in `r44`, `r43`, and newest upstream `dev-qubes` (`HEAD` `119f9b8f47`); not in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.
  - Ratings: `defect: high`, `trigger under Qubes defaults: low`.

## Verification

- Local `ledger_check.py`: `python3 /srv/lanes/xenwave/ledger_check.py X44-0291 LEDGER.tsv` -> `OK X44-0291 rows=25` (exit 0).
- Remote `ledger_check.py` on `aws`: verified against `/srv/qubes-lab/runs/completion-20261212/XF44-0291/LEDGER.tsv` before writing `STATUS`.
- Source review only; no lab runs, no PoC code, no external posts or pushes.

## Model Record (from session transcript)

- **Session model:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Refusal fallbacks:** none (`PI_SESSION_FILE` contains only `ai-gateway/gemini/gemini-4-neon` assistant messages across all steps: input/class review, source audit, duplicate/upstream verification, ledger/checklist/findings/summary authoring).
