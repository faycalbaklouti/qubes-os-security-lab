# EXP-U36 Finding 03: `QubesVM.shutdown()` exception handler clobbers `_power_state = "Halted"` back to `"Running"` on shutdown timeout/race, wedging the qube in `qubesd`'s power-state cache (`[bug:mid]`, tracker-only)

## Summary

Commit `bec21370` (`Cache libvirt domain state`) on `QubesOS/qubes-core-admin` `main` caches `self._is_running` and `self._power_state` on `QubesVM`, and `set_power_state()` (`qubes/vm/qubesvm.py:3034-3035`) returns early without querying libvirt whenever `self._power_state not in [None, "NA"]`.

In `QubesVM.shutdown()` (`qubes/vm/qubesvm.py:2044-2104`):
1. `old_power_state = self._power_state` records `"Running"`, `self._power_state = "Halting"` is set, and `change_libvirt_state(event="STOPPED", wait=wait, timeout=timeout)` awaits `self._lifecycle_waiter["STOPPED"]` (60 s default).
2. When the domain finishes shutting down right near the 60 s timeout (observed live on `logvm` at `18:37:29 -> 18:38:28`, `logs/l3_log_edge.py.log`), libvirt delivers `VIR_DOMAIN_EVENT_STOPPED` (`Halted: Shutdown`). `on_libvirt_domain_stopped()` (`qubesvm.py:1927-1937`) immediately sets `self._is_running = False` and `self._power_state = "Halted"`, then schedules `_domain_stopped_coro()`.
3. `_domain_stopped_coro()` does not resolve `_lifecycle_waiter["STOPPED"]` (`end_lifecycle_waiter("STOPPED")`, `qubesvm.py:1978`) until *after* `cancel_start()`, `domain-stopped`, and `domain-shutdown` async handlers finish. If the 60 s `asyncio.wait_for` in `change_libvirt_state` expires during that window (or if `xl shutdown -F` exits `rc=1` after a concurrent guest stop), `shutdown()` enters its outer `except Exception:` block (`qubesvm.py:2099-2100`):
   `self._power_state = old_power_state`
4. This unconditionally overwrites `self._power_state` back to `"Running"` while `self._is_running` is already `False` and the Xen/libvirt domain is gone (`xl list` has no `logvm`; `virsh -c xen:/// list --all` shows `logvm shut off`).
5. From that point until `systemctl restart qubesd` (`logs/l3b_log_enospc.py.log` `0a`–`0b`):
   - `qvm-start logvm` checks `is_halted()` (`get_power_state() == "Halted"`) and fails with `Domain is already running`.
   - `qvm-shutdown logvm` passes `not self.is_halted()`, runs `xl shutdown -F logvm`, fails with `'logvm is an invalid domain identifier (rc=-6)'`, and sets `self._power_state = "Running"` again.
   - `qvm-kill logvm` checks `if not self.is_running() and not self.is_paused():` (`qubesvm.py:2119`), sees `self._is_running == False`, and raises `QubesVMNotStartedError` without resetting `self._power_state`.
   - `qvm-remove logvm` fails `is_halted()`.

## Threat-model classification

- **Non-security reliability / cache-invalidation bug (`bug:mid`, `tracker-only`):** A guest can deliberately delay its own shutdown to ~59.9 s after `qvm-shutdown --wait`, wedging its own `QubesVM` entry in `qubesd` until `qubesd` is restarted, without affecting other qubes' confidentiality or integrity. `release4.3` is unaffected because `bec21370` is on `main` only.

## Duplicate check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE`, `GITHUB-SNAPSHOT/INDEX.json`, and upstream `qubes-core-admin` PRs (`#819`, `#1018`): no existing issue or PR covers this cache desynchronization.

## Evidence & reproduction

- Evidence tier: **live nested Qubes OS R4.4 lab** (`u36` on `aws4`, KSM on at L0, dom0 `boot_id=dd0eb0cf-7552-4e84-ad92-4d162043bd03`).
- Traces: `poc/l3_log_edge.py.log` (`18:37:29`–`18:39:00`), `poc/l3b_log_enospc.py.log` (`0a`–`0b`).
- Fix specification: `patch/PATCH-SPEC.md`.
