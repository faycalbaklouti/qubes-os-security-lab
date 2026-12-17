# Facts for the draft PR "Detach the old net qube in property-set:netvm [bug:low]" (QubesOS/qubes-core-admin)

Input for prose_writer.py, not a text to post. Written 17 Dec 2026 by Claude Opus 5.5 from `main` fb2b66d8 and the branch netvm-detach-on-set (fix 9b88c7d4, tests 8bea6f57, tree ef1bd7e4). The PR is opened as a draft.

## Title, exactly

Detach the old net qube in property-set:netvm [bug:low]

## Why it exists

ben-grande asked for it in the review of QubesOS/qubes-core-admin#1029 (comment r4959664519, 17 Dec): "It is worth it, because in the future, there might be a some rejection/exception raised on `property-pre-set:netvm`, and `pre_event` handlers should really avoid writing things. Even if it is a PR separate from this one." The PR carries a `For:` line with that comment's link.

## What breaks on main (visible)

1. Setting the default net qube to its current value (`qubes-prefs default_netvm <current value>`) disconnects the running qubes that use it: `property-pre-set:netvm` detaches each of them, and `property-reset:netvm` then skips the reattachment because the old and new values match. [shown on the installed stock qubes-core-dom0 4.3.53: after the call the running qube had no vif and its ping failed]
2. If a later qube's `property-pre-set:netvm` refuses a `default_netvm` change, the earlier qubes stay disconnected, and a paused one keeps a deferred change (unit test; no handler refuses that way today, which is ben's "in the future").

## What the change does (visible)

3. `property-pre-set:netvm` only checks the new value (the stopped-net-qube check).
4. `property-set:netvm` detaches the old vif right before attaching the new net qube, and records `deferred-netvm-original` for a paused qube; `apply_deferred_netvm()` fires `property-set:netvm` also for a deferred change to no net qube; `detach_network()` no longer requires the netvm property, since it takes the interface from the libvirt domain.

## Why it's a draft (visible, one sentence plus the question)

5. A libvirt error while detaching now comes after the new value is stored: the qube keeps its old vif while netvm shows the new one. Retrying a direct switch to another net qube calls detach again, but retrying a removal, a reset to the default or a default_netvm change doesn't retry the detach for the affected qube. (Unit-level experiment with a failing detach, in-memory values and mocked calls; a timeout alone makes libxl force the removal, so this needs a libvirt-level error.)
6. Direct question (the same one the reply in ben's review thread asks): should a failed detach in `property-set:netvm` be reported as an error, as a failed attach is today, or should it fail closed and disconnect the qube?

## Testing and verification (fold)

- Unit tests (CI container, the repository's tests): `test_210` (same default value) and `test_211` (a refused change after a running and a paused qube passed) fail on `main` and with the fix reverted, pass with the fix; a mutant that restores only the early deferred write fails `test_211` alone; `qubes/tests/vm/mix/net.py` and `test_208`/`test_209` pass unchanged. Full unit suite: the same failures as on `main` (container environment: storage pools, initial pools), none in the touched modules. black and pylint (10.00/10) clean; mypy the same 3 errors as `main`, in untouched files.
- Installed package, bare-metal Qubes OS 4.3.2 (KSM off), `qubes-core-dom0` 4.3.53 rebuilt with this change: `qubes-prefs default_netvm <its current value>` with a running qube on the default: stock, the qube's vif is gone and its ping fails (exit 2); with the change, the vif stays and the ping works (exit 0); stock again, gone and fails. With the change also: inherited net qube to an explicit one while running (reaches the new net qube), to none (cut off), paused change to none then resume (cut off after resume, `deferred-netvm-original` set while paused and cleared after), paused change to another net qube then resume (reaches only the new net qube's address), an HVM with the PV network driver to another net qube (works).
- Integration tests with this change (4.3.53 tree + change on PYTHONPATH, qubesd stopped): test_000, the six test_001 paused-qube tests and test_110 to test_114 of `VmNetworking_fedora-44-xfce` pass (12 tests, in three windows of 3, 6 and 3).
- Running templates whose netvm is at its default get one extra `detach_network()` call during a default_netvm change, which reads the domain XML and returns without detaching (no vif); the wrong old value they get comes from the default_netvm propagation on `main`.
- Proof page: PROOF_URL

## Trailer, exactly (last lines)

For: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519

Written with AI assistance: the change and its tests were written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, this text was drafted by WRITER_MODEL and trimmed by GPT 6.3 Astra, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host; nothing was checked by hand.

## Leave out

The HVM tests of #1029, Windows, libxl and the stubdomain, process or lane names, our earlier replies.
