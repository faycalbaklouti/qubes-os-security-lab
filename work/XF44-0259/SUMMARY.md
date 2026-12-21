# Summary — XF44-0259

## Scope

- **Chunk:** `X44-0259`
- **Tree:** `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` patch queue; Qubes patches `0622` and `0625` touch `xen/arch/x86/acpi/cpu_idle.c`)
- **Upstream comparison:** `/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`) and `r43` (`4.19.6-9` + patches `0624`, `0627`)
- **File span:** `xen/arch/x86/acpi/cpu_idle.c:1-1421` (36 functions)
- **Initial class:** `D0`
- **Class changes:** 11 functions moved `D0 -> G` (`monitor`, `mwait`, `sti_mwait_cli`, `mwait_idle_with_hints`, `acpi_processor_ffh_cstate_enter`, `acpi_idle_do_entry`, `acpi_idle_bm_check`, `errata_c6_workaround`, `update_last_cx_stat`, `update_idle_stats`, `acpi_processor_idle`); 25 functions stay `D0`

## Counts

- **Total functions:** 36
- **clean:** 16 (10 re-classed `G`, 6 `D0` host-timer/no-op callbacks invoked at runtime)
- **lead:** 2 (1 security / `G`, 1 `code-note` / `D0`)
- **unreachable:** 17 (15 dom0/CPU-offline only, 2 boot only)
- **not-built:** 1 (`print_cx_pminfo`, `#ifdef DEBUG_PM_CX` unset)
- **Leads filed:** 2
  - `LEAD X44-0259-01` (`xen/arch/x86/acpi/cpu_idle.c:743`, security, `G`, `defect: high`, `trigger under Qubes defaults: medium`): `acpi_processor_idle()` runs `process_pending_softirqs()`, `safe_halt()` (`sti; hlt`, line 542), and `local_irq_enable()` (lines 755, 794, 871, 880) before `rcu_idle_exit()`, and `mwait_idle_with_hints()` runs `sti_mwait_cli()` (line 87, 504) on Xeon `CPUIDLE_FLAG_IRQ_ENABLE` states while `cpu` is set in `rcu_ctrlblk.idle_cpumask`. Related to / caller-side of wave lead `X44-0190-02` (`xen/common/rcupdate.c:702`), additionally highlighting the in-sleep `safe_halt()` and `sti_mwait_cli()` hard-IRQ windows.
  - `LEAD X44-0259-02` (`xen/arch/x86/acpi/cpu_idle.c:1382`, `code-note`, `D0`, `defect: high`, `trigger under Qubes defaults: low`): Qubes patch `0625-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch` (`b80d15b058`) calls `mwait_idle_init(&cpu_nfb, true)` post-boot from dom0 `set_cx_pminfo()`, after `init_done()` has cleared, unmapped, and freed `[__init_begin, __init_end)` (`0xffff82d0403ab000`–`0xffff82d040459000` in built `r44` `xen-syms`). Verified in built `r44` `xen-syms` disassembly (`mwait_idle_init.cold`): with `mwait-idle-acpi=1` on a target Intel CPU, it unconditionally writes/reads unmapped `__initdata idle_cpu_acpi` (`0xffff82d040425dd0`), unconditionally reads unmapped `__initdata cmdline_table_str` (`0xffff82d040425f40`) via `__init cmdline_table_adjust()`, and can access `__initdata cmdline_states` / `__init get_cmdline_field` / `__init hpet_broadcast_init`. This unconditional `.init.data` fault is an `r44` rebase regression (`r43` patch `0627` had `idle_cpu_acpi` as `__read_mostly` and predated `cmdline_table_adjust()`). Also notes the companion unsynchronized `for_each_present_cpu` mutation race after `pm_idle = mwait_idle`.
- **Class changes:** 11 (`D0 -> G`)

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0259 LEDGER.tsv`: `OK X44-0259 rows=36` (exit code 0)
- `wave_status.py` `LEAD_RE` regex verified against every `## LEAD` line in `FINDINGS.md`: 2/2 matched cleanly, 0 malformed.

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0259--/2026-12-21T06-18-50-837Z_01a29740-b854-7429-87cb-78753e57ad67.jsonl`):

- **Setup, caller tracing, and class verification:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Exhaustive 36-function source audit, `xen-syms` binary check, and bug-class checklist (a–l):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Duplicate search (upstream git, `xsa-history.tsv`, tracker, `r43` diff) and `xenidx.py` variant check:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Deliverable writing (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`) and gate verification:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Refusal fallbacks:** none
