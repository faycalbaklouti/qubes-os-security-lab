# Audit Summary — Q44-G-0136

- **Chunk**: `Q44-G-0136` (`qubes-core-admin/qubes/vm/qubesvm.py:1225-2107`, tree `r44`, class `G`, 883 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Date (UTC)**: 2026-12-23
- **Ledger check**: `OK Q44-G-0136 rows=32` (exit 0)

## Exact Function Verdict Counts
- **Total functions**: 32
- **clean**: 25
- **lead**: 7 (`QubesVM._ensure_shutdown_handled`, `QubesVM.cancel_start`, `QubesVM.start`, `QubesVM.change_libvirt_state`, `QubesVM.on_libvirt_domain_stopped`, `QubesVM._domain_stopped_coro`, `QubesVM.shutdown`)
- **unreachable**: 0
- **not-built**: 0

## Leads Grouped by Confidence (4 distinct leads in `FINDINGS.md`)

### High Confidence (2)
- **LEAD Q44-G-0136-01** (`qubes-core-admin/qubes/vm/qubesvm.py:1732`, with `cancel_start:1516-1529`, `start:1583,1624,1679`, `_domain_stopped_coro:1944`): `start()` self-cancels via `async_shield(self.kill())` -> `cancel_start()`, returning before `destroy()` on `QubesVMError` and aborting `kill()` (leaving failed untrusted VMs running) and `_domain_stopped_coro` cleanup on non-`QubesVMError` exceptions; `CancelledError` also bypasses `except Exception` in `start()`, permanently wedging `_power_state = "Transient"`. New `r44` regression.
- **LEAD Q44-G-0136-02** (`qubes-core-admin/qubes/vm/qubesvm.py:2100`): `shutdown()` unconditionally restores `self._power_state = old_power_state` (`"Running"`) on timeout or `xl` failure after `on_libvirt_domain_stopped` already marked `"Halted"` and `_is_running = False`, permanently wedging the halted VM against `start`/`kill`/`shutdown`/`remove_from_disk` until `qubesd` restarts and breaking `DispVM._delete_domain()` disk cleanup. New `r44` regression.

### Medium Confidence (2)
- **LEAD Q44-G-0136-03** (`qubes-core-admin/qubes/vm/qubesvm.py:1790`, with `_domain_stopped_coro:1978-1981`, `suspend:2172`, `qubes/api/internal.py:371-373`): Unbounded `change_libvirt_state(event="PMSUSPENDED", timeout=None)` wait and missing failure of pending non-`STOPPED` waiters on `VIR_DOMAIN_EVENT_STOPPED` allows a compromised HVM guest (e.g., default `sys-net`/`sys-usb`) ignoring ACPI S3 or stopping mid-suspend to hang `vm.suspend()` and host `internal.SuspendPre` indefinitely. New `r44` regression (libvirt `libxlDomainPMSuspendForDuration` async return behavior to be confirmed live).
- **LEAD Q44-G-0136-04** (`qubes-core-admin/qubes/vm/qubesvm.py:1937`, with `_ensure_shutdown_handled:1493-1514`, `_domain_stopped_coro:1941`): `on_libvirt_domain_stopped()` drops saving the `_domain_stopped_coro` task in `self._domain_stopped_future` and sets `_power_state = "Halted"` prematurely before `_domain_stopped_coro` destroys a preserved guest-rebooted domain or stops storage, allowing concurrent `start()`/`vm_remove()` to race the preserved domain and causing `_domain_stopped_coro` to fail with `AssertionError`. New `r44` regression (narrow scheduling window for cross-boundary trigger).

### Low Confidence (0)
- None.
