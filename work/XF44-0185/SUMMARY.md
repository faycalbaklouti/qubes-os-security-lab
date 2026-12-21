# Summary — XF44-0185 (`X44-0185`, tree `r44`)

## Scope
- Chunk: `X44-0185` (`r44`, class `G`, 492 lines, 23 functions)
- Files: `xen/arch/x86/smp.c:1-452` (22 functions), `xen/arch/x86/string.c:1-40` (1 function)
- Reachability audit vs `scope.tsv`: Both files are correctly class `G` because 16 of 22 functions in `smp.c` (IPI, TLB/cache flush, call-function, and event-check paths) and `memmove()` in `string.c` are guest-reachable. Six functions in `smp.c` are unreachable by untrusted domains under Qubes defaults: `__stop_this_cpu`, `stop_this_cpu`, and `smp_send_stop` (dom0/panic `machine_restart()` only, `CONFIG_KEXEC` unset); `smp_send_nmi_allbutself` (only caller in disabled `crash.c`, `CONFIG_KEXEC` unset); and `cpu_up_helper` / `cpu_down_helper` (`XSM_PRIV`-gated `do_platform_op`/`do_sysctl`, `CONFIG_PV_SHIM` unset).

## Counts
- Total functions: 23
- `clean`: 16
- `lead`: 1
- `unreachable`: 6
- `not-built`: 0
- `ledger_check.py`: `OK X44-0185 rows=23`

## Leads by confidence
- **Defect high, trigger under Qubes defaults low:**
  - `X44-0185-01` (`xen/arch/x86/smp.c:51` — `send_IPI_shortcut`): `send_IPI_mask()` enters `send_IPI_shortcut(APIC_DEST_ALLBUT, vector, APIC_DEST_PHYSICAL)` explicitly with local interrupts enabled (`local_irq_is_enabled()` at `smp.c:95`), and `send_IPI_shortcut()` does not call `local_irq_save()`/`local_irq_restore()` around `apic_wait_icr_idle()` and `apic_write(APIC_ICR, cfg)`. On xAPIC systems (`!x2apic_enabled`), an IRQ handler that sends an IPI (e.g., `do_IRQ` -> `send_guest_pirq` -> `cpu_raise_softirq` -> `smp_send_event_check_cpu` -> `send_IPI_mask_{flat,phys}`) arriving between lines 57 and 61 leaves `APIC_ICR_BUSY` set, causing `send_IPI_shortcut()` to write `APIC_ICR` while delivery is pending. On xAPIC hardware where that drops a broadcast `INVALIDATE_TLB_VECTOR` or `CALL_FUNCTION_VECTOR` IPI, `flush_area_mask()` or `on_selected_cpus()` spins forever holding `flush_lock`/`call_lock` (host hang). Trigger under Qubes defaults is rated `low` because modern Qubes hosts typically run with `x2apic_enabled == true` (where `APIC_ICR_BUSY` does not apply), restricting exposure to xAPIC-mode hosts (no x2APIC, `ACPI_DMAR_X2APIC_OPT_OUT`, or `x2apic=0`). Present identically in `r43`, `r44`, and upstream Xen 4.23-unstable.

## Model record
- Source review, call-graph tracing, bug-class checklist, variant search, and findings write-up: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, all assistant turns in this session transcript; no refusal fallbacks occurred).
- No submitted code, patches, or public posts were written in this session (source-review finder lane only).
