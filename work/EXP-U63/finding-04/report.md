# EXP-U63 finding 04: `vm-config` values over 3,071 bytes break the feature call and the next start, and the failed start leaves a paused domain (independent live re-run of EXP-U36-04)

Verdict: **confirmed** on current `main`, with one narrowing (a plain `qvm-kill` clears the leftover). Tier: live, nested Qubes OS R4.4 development lab (KSM on at L0). Kind: reliability bug (`bug`, EXP-U36: bug:mid); only dom0 or a management qube allowed `admin.vm.feature.Set` can set `vm-config.*`. Tracker note only.

## Live results (script `40-f04.py`, fresh throwaway qubes for each case)

| Case | Result |
|---|---|
| Running qube, `vm-config.v3071` (3,071 bytes) | set rc 0; qubesd holds 3,071 bytes; the guest's `qubesdb-read` returns 3,071 bytes |
| Running qube, 3,072 and 4,096 bytes | `qvm-features` fails with "Got empty response from qubesd"; qubesd logs an unhandled `qubesdb.Error: (0, 'Error')` for `admin.vm.feature.Set`; qubesd still stores the value (3,072 and 4,096 bytes); the guest has no value |
| Halted fresh qube, 4,096 bytes, then `qvm-start` | the feature set succeeds (rc 0); the start fails ("Start failed: (0, 'Error')" during "Starting Qubes DB"); the cleanup `kill()` logs "Cancelling domain startup" and then dies with "Task exception was never retrieved ... QubesVM.kill() ... qubesvm.py line 2117 ... qubesdb.Error"; the qube stays `Transient` with a paused Xen domain (`xl list` `--p---`, libvirt "paused") |
| `qvm-kill` on that qube | rc 0; the qube becomes `Halted` and the domain is gone |
| Control: fresh qube with 3,071 bytes | starts; the guest reads 3,071 bytes |

Code (fb2b66d8): `qubes/ext/vm_config.py` checks the key (`len(config) > 52`, message still says "46 bytes") but not the value size, writes to QubesDB at runtime and at `domain-qdb-create`. `cancel_start()` (`qubesvm.py:1516-1529`) re-raises any exception other than `QubesVMError` or `CancelledError` from `await self.startup_task`, which aborts `kill()` before `libvirt_domain.destroy()`.

## Differences from EXP-U36 and EXP-U36-ver

- Matches: the 3,071/3,072 boundary, the unhandled error, the value kept in qubesd, the failed start and the aborted `kill()`.
- Narrows: the failed start left a **paused** domain (EXP-U36-ver saw the same), and `qvm-kill` cleared it without a qubesd restart. The key-validation ordering overlap stays a duplicate of tracker Advisory 42 and is not re-claimed.
