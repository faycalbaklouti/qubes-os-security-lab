# Summary: XF44-0298 (chunk X44-0298, tree r44)

## Counts

- Functions audited: 18
- clean: 5 (`symbols_expand_symbol`, `get_symbol_offset`, `is_active_kernel_text`, `symbols_lookup`, `do_sysctl`)
- lead: 0
- unreachable: 11 (`reboot_or_halt`, `hwdom_shutdown`, `stopmachine_set_state`, `stopmachine_wait_state`, `stop_machine_run`, `stopmachine_action`, `cpu_callback`, `cpu_stopmachine_init`, `symbols_get_symbol_type`, `xensyms_read`, `symbols_lookup_by_name`)
- not-built: 2 (`test_lookup`, `test_symbols`)

## Leads by confidence

None. No threat-model security leads were found across `xen/common/shutdown.c`, `xen/common/stop_machine.c`, `xen/common/symbols.c`, and `xen/common/sysctl.c` under Qubes OS defaults.

## Dom0-only defects noted (outside threat model)

Two clear dom0-only defect areas were observed during the review and documented in `FINDINGS.md` (not filed as security leads because dom0 is trusted):

1. `xen/common/symbols.c:209-226,233` (`xensyms_read`, reached only via dom0 `XENPF_get_symbol`): non-sequential read of a trailing END symbol at `symbols_num_addrs - 1` overwrites `next_offset` past `symbols_names[]` while leaving `next_symbol` stale, causing an out-of-bounds read into `symbols_markers[]` and buffer overflow of `static char name[KSYM_NAME_LEN + 1]` (`xen/arch/x86/platform_hypercall.c:895`) on a subsequent matching `*symnum`; line 233 also reads 1 byte past `symbols_names[]` when the final entry is a non-END symbol. Present in `r44` and upstream 4.23-unstable (`dev-qubes`), not in `r43`.
2. `xen/common/sysctl.c:189-228` (`do_sysctl`, `XEN_SYSCTL_page_offline_op`, reached only by dom0 after `xsm_sysctl(XSM_PRIV, op)`): `uint32_t` arithmetic `(end - start + 1)` wraps to `0` for `start = 0, end = UINT32_MAX`, causing `xmalloc_array(uint32_t, 0)` to return non-NULL `ZERO_BLOCK_PTR` (`0x10`) and crash Xen on write in `offline_page`/`online_page`/`query_page_offline`; line 202 also fills `uint32_t` elements byte-wise with `PG_OFFLINE_INVALID` (`0x01`), producing `0x01010101` per element. Present in `r43`, `r44`, and upstream 4.23-unstable (`dev-qubes`).

## `scope.tsv` reachability check

- `xen/common/shutdown.c`: class `D0` holds, but the note ("domctl, sysctl or platform_op ... or by debug keys") is inaccurate; `hwdom_shutdown()` is reached via `domain_shutdown()` (`xen/common/domain.c:1397`) when `is_hardware_domain(d)` (dom0 `SCHEDOP_shutdown`, `SCHEDOP_remote_shutdown`, `VCPUOP_down`, `domain_crash`, or watchdog).
- `xen/common/stop_machine.c`: class `D0` and note are accurate (`do_platform_op` and `do_sysctl` `XSM_PRIV`, plus boot).
- `xen/common/symbols.c`: the `D0` note misses that a PV64 stub domain can trigger `symbols_lookup()` -> `get_symbol_offset()` and `symbols_expand_symbol()` via `asm_domain_crash_synchronous()` (`xen/arch/x86/traps.c:2253`) -> `printk("%pS")` -> `vsprintf.c:pointer()`, and hypervisor-mode `BUG`/`WARN` calls `is_active_kernel_text()`. However, `addr` is Xen's own RIP/stack word rather than guest-controlled input, and symbol tables are build-time read-only data. `xensyms_read()` and `symbols_get_symbol_type()` are dom0-only (`XENPF_get_symbol`), `symbols_lookup_by_name()` has no built callers (`CONFIG_LIVEPATCH` and `CONFIG_SELF_TESTS` disabled), and `test_lookup()`/`test_symbols()` are not built (`CONFIG_SELF_TESTS` disabled).
- `xen/common/sysctl.c`: class `G` and note are accurate (`copy_from_guest` and `interface_version` check execute for any guest before `xsm_sysctl(XSM_PRIV, op)` rejects non-dom0 callers with `evaluate_nospec(d->is_privileged)` and no copy-back).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0298 LEDGER.tsv`: `OK X44-0298 rows=18`
- `LEDGER.times`: 18 incremental per-function UTC timestamps recorded in source order.

## Model record

- Source review, caller/XSA analysis, checklist, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns in session transcript; no refusal fallbacks).
