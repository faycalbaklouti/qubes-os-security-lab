# EXP-U36 Finding 03 — Maintainer-View Patch Specification (for Fable 5.2 Writer / Tracker Note)

Per the 14 Dec rule, non-security findings become tracker notes and patches are authored by Claude Fable 5.2 rather than Gemini.

## Required code change in `QubesOS/qubes-core-admin` (`main`)

1. **`qubes/vm/qubesvm.py:2099-2104` (`QubesVM.shutdown()`):**
   - In `except Exception as ex:`, do not unconditionally set `self._power_state = old_power_state`. Instead, invalidate the cached power state (`self._power_state = None`, or set `self._power_state = old_power_state if self.is_running() else "Halted"` and call `self.set_power_state()`), matching `QubesVM.kill()`'s error handler at `qubesvm.py:2137-2138` (`self._is_running = None; self._power_state = None`).
2. **Also harden `QubesVM.kill()` (`qubes/vm/qubesvm.py:2119-2126`):**
   - If `not self.is_running() and not self.is_paused()`, ensure `self._power_state = "Halted"` before raising `QubesVMNotStartedError(self)` so any stale non-`Halted` `_power_state` cannot survive `kill()`.
3. **Unit test (`qubes/tests/vm/qubesvm.py`):**
   - Simulate `on_libvirt_domain_stopped` firing (`_is_running = False`, `_power_state = "Halted"`) before `_lifecycle_waiter["STOPPED"]` resolves while `shutdown(wait=True, timeout=...)` raises `asyncio.TimeoutError`; assert `vm.get_power_state() == "Halted"` and `vm.is_halted() is True` after `QubesVMShutdownTimeoutError`.
