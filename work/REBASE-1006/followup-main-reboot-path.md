# Follow-up (not part of #1006): main's reboot path fails, so a qube that reboots itself is left stopped

Found while testing the #1006 rebase. This is ben-grande's code from QubesOS/qubes-core-admin#810 (merged 13 Dec)
and `0958ccbc` (14 Dec). Nothing has been posted; the orchestrator decides whether a lane reports it (issue or a
small PR to QubesOS/qubes-core-admin).

## What breaks (main `e4f81ba1`, with a libvirt that reports the reboot reason)

1. `QubesVM._domain_stopped_coro()` calls `self._check_reboot_counter()`, which doesn't exist; the method is
   `_check_and_increment_reboot_counter()` (`git grep` on main: one call, no definition). Every guest-initiated
   reboot raises `AttributeError` in the stop handler, so `domain-stopped`/`domain-shutdown` never fire, the qube is
   not started again, and with `on_reboot=preserve` the old Xen domain stays (`---sr-`) holding its memory.
2. `SystemState.save_mem()` compares `info[0]["domid"]` (int, from `xc.domain_getinfo()`) with `domid` (str, from the
   qmemman socket), so it always logs "domain was removed before saving memory" and fails; past that, it indexes the
   result list as a dict (`info["maxmem_kb"]`). So no reservation can succeed even with (1) fixed.
3. `release_unclaimed_mem()` logs `"releasing reserved domain %d"` with the str domid: a "Logging error" traceback in
   the qmemman journal on every release (harmless otherwise).

## Evidence (bare-metal Qubes 4.3.2 host, KSM off, main's qubes-core-dom0 RPM, libvirt 10.5.0-3 + qubes-core-libvirt patch 0020)

From `proof-for-publish/QubesOS__qubes-core-admin__1006-rebased/raw/run3/logs3/run3.log` (qube `m4`, `allowed_reboots` 1, `reboot now` as root):

```
[10:14:42] [B rbmain] after 80.4 s: m4 Halted xid=62 not restarted
[10:14:42] [B rbmain] old domain 62 in Xen: e2e-rebase-1006-m4                          62   730     1     ---sr-       5.0
[10:14:50] [B rbmain] qubesd: 'Reboot requested'=0 AttributeError=2 '_check_reboot_counter'=3 'Starting domain after domain stop'=0 'Couldn't send'=0 tracebacks=1
[10:22:49] [B rbmainfix] after 4.6 s: m4 Transient xid=71 restarted as xid 7171
[10:22:57] [B rbmainfix] qmemman: save requests=1 claim requests=1 'holds'=1 'deletion as it will reboot'=1 'removed before saving memory'=0 OK responses=2 FAIL responses=0 tracebacks=0
```

(`restarted as xid 7171` is a log-format slip in my script: it prints the new xid twice, so it means xid 71.)
Unit-level check of (2) and (3): `unit/check-main-reboot-bugs.py` and its output `unit/main-reboot-bugs-unit.txt`.

## Fix used in the test builds (`build/test-only-reboot-fixes.patch`, 3 lines)

`self._check_reboot_counter()` -> `self._check_and_increment_reboot_counter()`; in `save_mem()`:
`str(info[0]["domid"]) != domid` and `info[0]["maxmem_kb"]`. A real PR would also fix the `%d` log format and add unit
tests (the qubesvm stop-handler tests and a `save_mem()` test with a str domid).

## Duplicate check (14 Dec)

GitHub search for `_check_reboot_counter` in QubesOS/qubes-core-admin and QubesOS/qubes-issues: 0 results. ben's
draft #901 ("Restart RPC", head `ebfccb91`) still contains the same call.
