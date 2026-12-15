# EXP-U63 finding 03: qubesd keeps reporting a qube as running after a shutdown that ends at the shutdown timeout (independent live re-run of EXP-U36-03)

Verdict: **confirmed** on current `main` with assisted timing. Tier: live, nested Qubes OS R4.4 development lab (KSM on at L0); the timing was set up by a test unit inside the guest. Kind: reliability bug (`bug`, EXP-U36: bug:mid); it affects only the management state of the qube that delays its own shutdown. Tracker note only.

## What breaks

When a qube finishes shutting down within the last moment before `shutdown_timeout`, while qubesd is still running its stop handlers, the timed-out wait makes `QubesVM.shutdown()` restore the old power state (`qubes/vm/qubesvm.py:2099-2100`, `self._power_state = old_power_state`). The libvirt stop event had already set it to `Halted` (`qubesvm.py:1927-1928`). Because `set_power_state()` keeps a cached value (`qubesvm.py:3034-3035`), qubesd then reports the qube as `Running` with no Xen domain until qubesd is restarted.

## Live results (script `60-f03.py`)

A runtime systemd unit in the guest held its shutdown for a set time; `shutdown_timeout` was 20 s; calibration: shutdown took 8.26 s with a 5 s hold.

| Hold | `qvm-shutdown --wait` | Xen domain | libvirt | qubesd power state |
|---|---|---|---|---|
| 14.74 s | 17.96 s, rc 0 | gone | shut off | Halted |
| 15.24 s | 19.38 s, rc 0 | gone | shut off | Halted |
| 15.74 s | 19.12 s, rc 0 | gone | shut off | Halted |
| 15.99 s | 20.39 s, "Retrying shutdown of qubes that timed out", "Killing timed out qubes" | gone | shut off | **Running** |
| 16.24 s | 20.25 s, same messages | gone | shut off | **Running** |

In the 15.99 s trial, qubesd logged "Halted: Shutdown" 19 s after "Begin shutting down", then the client's retry hit `xl shutdown -F` failing with "slowstop is an invalid domain identifier (rc=-6)". While wedged: `qvm-ls` showed `Running`, `qvm-start` failed with "Domain is already running", `qvm-shutdown` failed again, and `qvm-kill` exited 0 without changing the state. `systemctl restart qubesd` cleared it (state `Halted`). The sweep stopped after two hits.

## Differences from EXP-U36 and EXP-U36-ver

- Matches: the cached state after a timed-out shutdown, the failed start, recovery only by a qubesd restart.
- Narrows: with a 20 s timeout, the state wedged in both trials whose `qvm-shutdown --wait` took 20.3-20.4 s (holds of 15.99 and 16.24 s; the domain halted about 19 s after the shutdown began). It did not wedge in the three trials that took 18.0-19.4 s. This is a forced timing, not a natural failure rate. The guest controls its own shutdown duration, so a qube can put only its own management state into this condition. `qvm-kill` did not raise an error to the caller here (rc 0) but left the state unchanged.
- Not tested: the code fix in the PATCH-SPEC.
