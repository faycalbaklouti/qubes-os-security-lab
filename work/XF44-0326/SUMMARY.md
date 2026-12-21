# Summary for XF44-0326 (chunk X44-0326, tree r44, class BOOT)

## Counts
- **File reviewed:** `xen/arch/x86/cpu/mwait-idle.c:1491-2070` (580 lines, Qubes patch `0625-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch`)
- **Functions:** 13 (`built=yes` for all 13)
- **Verdicts:**
  - `unreachable`: 9 (`skx_idle_state_table_update`, `spr_idle_state_table_update`, `mwait_idle_state_table_update`, `get_cmdline_field`, `validate_cmdline_cstate`, `mwait_idle_cpu_tweak`, `mwait_idle_cpu_init`, `mwait_idle_resume`, `mwait_pc10_supported`)
  - `lead`: 4 (`cmdline_table_adjust`, `mwait_idle_state_table_from_acpi`, `mwait_idle_probe`, `mwait_idle_init` — all `code-note`, not security)
  - `clean`: 0
  - `not-built`: 0
- **Class changes:** 6 (`BOOT -> D0`; **0 moved to `G`**; 7 remain `BOOT`)
  - Moved `BOOT -> D0`: `mwait_idle_state_table_from_acpi`, `mwait_idle_probe`, `mwait_idle_cpu_tweak`, `mwait_idle_cpu_init`, `mwait_idle_init`, `mwait_idle_resume` (post-boot dom0-only hypercall reach via `do_platform_op`/`compat_platform_op` under `xsm_platform_op(XSM_PRIV)` or `do_sysctl` under `xsm_sysctl(XSM_PRIV)`).
  - Remain `BOOT`: `skx_idle_state_table_update`, `spr_idle_state_table_update`, `mwait_idle_state_table_update`, `get_cmdline_field`, `validate_cmdline_cstate`, `cmdline_table_adjust`, `mwait_pc10_supported`.
- **Security leads (attacker-reachable):** 0
- **Code-note leads (dom0-only memory-safety / section-protection bugs):** 4 (all `defect: high`, `trigger under Qubes defaults: low`)

## Leads Summary

| Lead ID | Location | Kind | Defect | Trigger (Qubes defaults) | Summary & Duplicate Status |
|---|---|---|---|---|---|
| `X44-0326-01` | `xen/arch/x86/cpu/mwait-idle.c:1847` | `code-note` (`D0`) | `high` | `low` | **New (missed by `XF44-0259`):** `mwait_idle_probe(true)` writes `icpu = idle_cpu_acpi;` to `__ro_after_init icpu` (`0xffff82d040368520` inside `PAGE_HYPERVISOR_RO`), causing an unconditional fatal write-protection `#PF` post-boot under `mwait-idle-acpi=1` (`r44` / `dev-qubes` regression from Xen 4.22 rebase). |
| `X44-0326-02` | `xen/arch/x86/cpu/mwait-idle.c:1817` | `code-note` (`D0`) | `high` | `low` | `mwait_idle_state_table_from_acpi()` writes and `mwait_idle_probe(true)` reads `__initdata idle_cpu_acpi` (`0xffff82d040425dd0` in unmapped/freed `.init.data`), causing a fatal `#PF` (`r44` / `dev-qubes` regression; callee-side counterpart of `LEAD X44-0259-02`). |
| `X44-0326-03` | `xen/arch/x86/cpu/mwait-idle.c:1891` | `code-note` (`D0`->`BOOT`) | `high` | `low` | `mwait_idle_probe(true)` unconditionally calls `__init cmdline_table_adjust()`, reading unmapped `__initdata cmdline_table_str` (`0xffff82d040425f40`) and, if `mwait-idle.table=` is set, accessing `__initdata cmdline_states` and calling outline `__init get_cmdline_field` (`0xffff82d0403dc810`) (`r44` / `dev-qubes` regression; callee-side counterpart of `LEAD X44-0259-02`). |
| `X44-0326-04` | `xen/arch/x86/cpu/mwait-idle.c:2029` | `code-note` (`D0`) | `high` | `low` | `mwait_idle_init(&cpu_nfb, true)` calls unmapped `__init hpet_broadcast_init()` (`0xffff82d0403fa700` in `r44`, `0xffff82d0403ea4c0` in `r43`) on non-ARAT CPUs (`r44`, `r43`, and `dev-qubes`; callee-side counterpart of `LEAD X44-0259-02` and `EXP-U16/tools/gen_cc.py:73`). |

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0326 LEDGER.tsv` -> `OK X44-0326 rows=13` (exit 0).
- Validated all 4 `## LEAD` headers in `FINDINGS.md` against `wave_status.py`'s `LEAD_RE`.
- Verified ELF symbol addresses and `mwait_idle_init.cold` disassembly directly in built `r44` and `r43` `xen-syms`.
- Verified `xen/arch/x86/cpu/mwait-idle.c` in `r44` is byte-identical (`diff` exit 0) to newest upstream `/srv/qubes-lab/repos/xen` (`QubesOS/xen dev-qubes` HEAD `119f9b8f47`).

## Model Record (from session transcript)
- **Session transcript:** `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XF44-0326--/2026-12-21T07-22-38-226Z_01a2977b-1f12-787a-9a02-c63e3ffefe2e.jsonl`)
- **All steps (class check, caller/XSM tracing, source review, `xen-syms` verification, duplicate & variant search, `LEDGER.tsv`/`LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript, no refusal fallbacks).
