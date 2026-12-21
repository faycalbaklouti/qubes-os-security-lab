# Summary - Lane XF43-0085 (Chunk X43-0085)

- **Chunk**: `X43-0085` (`r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 `60777e871b5a`)
- **File**: `xen/arch/x86/acpi/cpu_idle.c:1438-1723` (286 lines, 8 functions, all `built=yes`; Qubes patch 627 touches `cpuidle_presmp_init`)
- **Initial class**: `D0` -> **Final class**: `D0` (`0` class changes)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 8 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 8 |
| `not-built` | 0 |
| Class changes (`D0 -> G`) | 0 |
| Security leads | 0 |
| Dom0-only `code-note` leads | 0 |

## Summary of Review

- **Class check**: All 8 functions remain non-G (`D0` / boot-only). Under Qubes OS defaults (`CONFIG_XSM` unset, `CONFIG_PV_SHIM` unset), `pmstat_get_cx_nr`, `pmstat_get_cx_stat`, and `pmstat_reset_cx_stat` are gated by `xsm_sysctl(XSM_PRIV)` (`xen/common/sysctl.c:45`, dummy policy `is_control_domain`); `cpu_callback` and `amd_cpuidle_init` run only at boot or via `XSM_PRIV` CPU hotplug/core-parking/S3-resume hypercalls; `cpuidle_presmp_init` is a boot-only `__init` `presmp_initcall`; `cpuidle_disable_deep_cstate` is reached only from boot `__init` `tsc_check_writability` or dom0-only physical RTC port `0x70-0x71` writes (`rtc_guest_write` -> `handle_rtc_once`, gated by `ioports_access_permitted` and `is_hardware_domain`); and `cpuidle_using_deep_cstate` is reached only from boot or `XSM_PRIV` `platform_op` paths.
- **Memory-safety & XSA check**: No memory-safety bugs were found in lines 1438-1723 (checked stack bounds against `ACPI_PROCESSOR_MAX_POWER=12`, `last_state_idx` invariants, zero-initialization of `usage`/`res`/`hw_res`, checked `copy_to_guest*` calls, tick callback initialization order, and `on_selected_cpus` vs `cpu_down` `stop_machine_run` exclusion). `XSA-471` (`01429bbb0a61`) applies to `mwait_idle_with_hints()` outside this chunk. Non-memory-safety functional quirks (not leads) are noted in `FINDINGS.md`.
- **Upstream comparison**: Checked against `r44` and newest upstream `QubesOS/xen` (`dev-qubes` HEAD `119f9b8f47`).

## Gate Check

```
python3 /srv/lanes/xenwave/ledger_check.py X43-0085 LEDGER.tsv
OK X43-0085 rows=8
```

## Model Record

Verified from the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF43-0085--/2026-12-21T07-05-03-791Z_01a2976b-082f-7e6a-af1e-cda4c7917660.jsonl`):
- Setup, caller tracing, class check, per-function source audit, upstream/XSA comparison, ledger generation, gate validation, and deliverable write-up: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallback occurred).
