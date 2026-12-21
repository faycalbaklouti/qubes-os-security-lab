# Summary — Lane XF43-0104 (Chunk X43-0104)

- **Chunk:** `X43-0104` | tree `r43` (Xen `4.19.6` + `release4.3` rel 9, touched by Qubes patch `0627`) | setup class `BOOT` | `xen/arch/x86/cpu/mwait-idle.c:1-1477`
- **Functions reviewed:** `8` (`built=yes`: 8)
  - `clean`: `0`
  - `lead`: `1` (`mwait_idle`)
  - `unreachable`: `7` (`auto_demotion_disable`, `byt_auto_demotion_disable`, `c1e_promotion_enable`, `c1e_promotion_disable`, `ivt_idle_state_table_update`, `irtl_2_usec`, `bxt_idle_state_table_update`)
  - `not-built`: `0`
- **Class changes:** `1` (`mwait_idle`: `BOOT -> G`; see `CLASS.md`). The other 7 functions remain `BOOT`.
- **Leads (`2` in `FINDINGS.md`):**
  1. `LEAD X43-0104-01` (`xen/arch/x86/cpu/mwait-idle.c:1098`, security, class `G`, `defect: high`, `trigger under Qubes defaults: medium`): `mwait_idle()` runs `process_pending_softirqs()`, `sti_mwait_cli()` (on `CPUIDLE_FLAG_IRQ_ENABLE` states), and `local_irq_enable()` before `rcu_idle_exit()`, allowing active RCU read-side critical sections (`sched_res_rculock`, `timer_cpu_read_lock`, `pirq_tree` radix-tree lookups) to run while `cpu` is excluded from RCU grace periods via `rcu_ctrlblk.idle_cpumask`. Present identically in `r44` and newest upstream `dev-qubes` (`119f9b8f47` / `mwait-idle.c` `b80d15b058`); same root-cause family as `r44` wave leads `X44-0190-02`, `X44-0259-01`, and `X44-0325-01`.
  2. `LEAD X43-0104-02` (`xen/arch/x86/cpu/mwait-idle.c:88`, `code-note`, non-security, class `BOOT` / dom0-only, `defect: medium`, `trigger under Qubes defaults: low`): Qubes patch `0627` removed `__initdata` from `opt_mwait_idle` and `preferred_states` but left `preferred_states_mask` marked `__ro_after_init` (`:88`). When booted with non-default `mwait-idle-acpi=1` and `preferred-cstates=...` on an Intel CPU absent from `intel_idle_ids[]`, post-boot `set_cx_pminfo()` -> `mwait_idle_init(&cpu_nfb, true)` -> `mwait_idle_probe(true)` (`:1742,1758`) writes to read-only `.data.ro_after_init` (`PAGE_HYPERVISOR_RO` set by `init_done()` at `xen/arch/x86/setup.c:774-777`), causing a fatal hypervisor `#PF`. Specific to `r43` (`preferred_states_mask` was removed in `r44` commit `217db3fe62`, where patch `0625` instead faults on `__ro_after_init icpu` / `__initdata idle_cpu_acpi`, tracked in `X44-0325-02` / `X44-0259-02`).
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0104 LEDGER.tsv` -> `OK X43-0104 rows=8`.
- **Deliverables written to `/srv/qubes-lab/runs/completion-20261212/XF43-0104/` on `aws`:** `LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`.

## Model Record (from session transcript)

- **All steps (source audit, class check, checklist a–l, duplicate/variant search, ledger and internal lane deliverables):** `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`, verified from `PI_SESSION_FILE` and `out.jsonl`; 0 refusal fallbacks). No submitted code or user-facing prose was produced.
