# EXP-U36 Finding 04 — Maintainer-View Patch Specification (for Fable 5.2 Writer / Tracker Note)

Per the 14 Dec rule, non-security findings become tracker notes and patches are authored by Claude Fable 5.2 rather than Gemini.

## Required code changes in `QubesOS/qubes-core-admin` (`main`)

1. **`qubes/ext/vm_config.py` (building on Advisory 42 `s5b` pre-set validation):**
   - Validate `len(str(value).encode("utf-8")) <= 3071` in `domain-feature-pre-set:*` (raising `qubes.exc.QubesValueError("VM config value must not exceed 3071 bytes")`), and fix the key-length error message from `"46 bytes"` to `"52 bytes"`.
2. **`qubes/vm/qubesvm.py:1520-1530` (`QubesVM.cancel_start()`):**
   - Wrap `await self.startup_task` so an already-failed `startup_task` exception (other than `asyncio.CancelledError`, which is already handled or expected) does not abort `kill()` / `shutdown()` before `self.libvirt_domain.destroy()` tears down the half-started libvirt/Xen domain.
3. **Unit tests (`qubes/tests/ext_vm_config.py`, `qubes/tests/vm/qubesvm.py`):**
   - Assert `vm.features["vm-config.x"] = "a" * 3072` raises `QubesValueError` without mutating `vm.features`, while `"a" * 3071` succeeds.
   - Assert that when `create_qdb_entries()` raises inside `start()`, `kill()` still invokes `libvirt_domain.destroy()` and resets `_power_state` to `"Halted"` rather than leaving `"Transient"`.
