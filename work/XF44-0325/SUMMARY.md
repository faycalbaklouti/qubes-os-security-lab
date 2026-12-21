# Summary — XF44-0325 (Chunk X44-0325)

- **Chunk:** `X44-0325` (`tree r44`, `xen/arch/x86/cpu/mwait-idle.c:1-1490`, setup class `BOOT`, 1,490 lines, 9 functions)
- **Lane directory on `aws`:** `/srv/qubes-lab/runs/completion-20261212/XF44-0325/`

## Counts

| Metric | Count |
|---|---:|
| Functions in chunk | 9 |
| `clean` | 0 |
| `lead` | 1 |
| `unreachable` | 8 |
| `not-built` | 0 |
| Class changes (`BOOT -> G`) | 1 (`mwait_idle`) |
| Functions remaining `BOOT` | 8 |
| Leads in `FINDINGS.md` | 2 (1 security, 1 `code-note`) |

## Leads

1. **`LEAD X44-0325-01`** (`xen/arch/x86/cpu/mwait-idle.c:1083`, **security**, `defect: high`, `trigger under Qubes defaults: medium`): `mwait_idle()` (re-classed `BOOT -> G`) calls `rcu_idle_enter(cpu)` and then runs `process_pending_softirqs()`, `sti_mwait_cli()` (on `skx_cstates`/`icx_cstates` C1 with `CPUIDLE_FLAG_IRQ_ENABLE`), and waking hard IRQs immediately after `local_irq_enable()` (`:1091, :1127`) before `rcu_idle_exit(cpu)` (`:1092, :1135`). Waking passthrough PCI interrupts (`sys-net`/`sys-usb`) execute lockless RCU `radix_tree_lookup()` traversals (`__do_IRQ_guest`) while `cpu` is excluded from concurrent RCU grace periods in `rcu_ctrlblk.idle_cpumask`. Present in `r44`, `r43`, and newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`); Intel `mwait_idle()` caller-side counterpart of `X44-0190-02` (`rcupdate.c`) and `X44-0259-01` (`acpi_processor_idle`).
2. **`LEAD X44-0325-02`** (`xen/arch/x86/cpu/mwait-idle.c:111`, **`code-note`**, `defect: high`, `trigger under Qubes defaults: low`): Qubes patch `0625` (`b80d15b058`) calls `mwait_idle_init(&cpu_nfb, true)` -> `mwait_idle_probe(true)` from dom0 `set_cx_pminfo()` after `init_done()` has freed/unmapped `.init.data`/`.init.text` and mapped `.data.ro_after_init` read-only. In `r44` and `QubesOS/xen` `dev-qubes` HEAD (`119f9b8f47`), this writes read-only `__ro_after_init` `icpu` (`:111`), accesses unmapped/freed `__initdata` (`idle_cpu_acpi` at `:1305`, `cmdline_table_str` at `:82`, `cmdline_states` at `:141`), and calls freed `.init.text` `get_cmdline_field()` (`:1587`), causing a deterministic hypervisor `#PF` crash when `mwait-idle-acpi=1` activates on an Intel CPU absent from `intel_idle_ids`. Not present in `r43` (where `icpu` was a mutable pointer, `idle_cpu_acpi` was `__read_mostly`, and `cmdline_table_adjust` did not exist). Dom0-only (`XSM_PRIV`) and opt-in (`opt_mwait_idle_acpi` defaults to `false`), so not a security issue under the Qubes OS threat model.

## Validation

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0325 LEDGER.tsv`: `OK X44-0325 rows=9` (verified on both `aws2` and `aws`).
- `wave_status.py` `LEAD_RE` check on `FINDINGS.md`: 2/2 `## LEAD` lines parsed cleanly, 0 malformed.
- All deliverables written to `/srv/qubes-lab/runs/completion-20261212/XF44-0325/` on `aws`: `LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `STATUS` (written last).

## Model Record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0325--/2026-12-21T07-22-34-596Z_01a2977b-10e3-7553-a548-096950f9f5b3.jsonl`
- All steps (input discovery, reachability/class check, exhaustive 9-function source audit, bug-class checklist `a`-`l`, upstream/`r43`/tracker duplicate checks, `xenidx.py` variant checks, `LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `STATUS`): **`ai-gateway/gemini/gemini-4-neon`** (`reasoning: xhigh`; 100% of assistant turns, no refusal fallback triggered).
