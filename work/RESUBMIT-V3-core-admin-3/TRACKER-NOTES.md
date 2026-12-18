# Tracker notes from RESUBMIT-V3-core-admin-3 (16 Dec 2026)

Written by Claude Opus 5.5. Not for submission as they stand; none is a security issue.

## 1. QubesOS/qubes-core-admin#1006 is withdrawn; its open cases

The public page is proof-for-publish/QubesOS__qubes-core-admin__1006-withdraw/README.md (the withdraw comment links it). In short: #1006 stops counting Xen's free memory in qmemman's significance sum when memory is plentiful. On main, that term is also what corrects a target left wrong by an earlier balance, so every review round found another state that main repairs and the change doesn't. Of the nine rounds (plan, patch 1-3, shape 1-2, and three patch rounds of the second rework), seven cases are handled in the unshipped branch r1006v8 (tree 8bfe8b2b, bundle PR-1006/withdraw/r1006v8.bundle, for reference only). These stay open:

- After a donor timeout, a target above an unchanged maxmem is never corrected (reproduced in the CI container: main 3041.476 -> 3000 MiB at the third report, the branch keeps 3041.476 MiB). The overshoot itself is main's: the timeout path hands out all free memory above the reserve, bounded by neither the computed target nor maxmem. A cap there is its own change on main.
- The reservation on reboot: once main's save_mem() works (note 2), an idle host with fewer balances needs a scheduled balance to release an unclaimed reservation.
- The 5 s interval and the 300 MiB growth limit have no basis in qmemman's existing thresholds, and the final branch was never measured on a live system.
- Round 3's non-blocking points: a direct test of has_unknown_domains() with known, unknown and dying domains; a worker test that can't leave a thread waiting on the module condition if an assertion fails; the commit-message wordings.

The design question for a maintainer: whether a rate limit should sit in front of the existing significance check (keeping main's repair term) instead of changing what the check counts.

## 2. qmemman: the memory reservation on qube reboot never takes effect (main only)

See PR-1006/TRACKER-NOTE-save_mem.md (unchanged since 10:36Z): save_mem() compares Xen's integer domid with the socket's string and indexes a list as a dict, so qmemman answers FAIL to every save request on main fb2b66d8; release4.3 doesn't have 7b50ef36. Two-line fix described there. No user report, so it stays in the tracker.


## 3. qubesd: one qube's error in property-set:netvm still stops a default_netvm change (main, 17-18 Dec)

Written by Claude Opus 5.5 while checking QubesOS/qubes-core-admin#1042 against ben-grande's #1044 comment (7821201640). It isn't a #1042 change, and no security impact is shown. It goes to the lane that answers #1044 (RESUBMIT-V3-core-admin-1029).

`Qubes.on_property_set_default_netvm()` fires `property-reset:netvm` for every qube that follows the default, after the new default is stored. In `NetVMMixin.on_property_set_netvm()` on main fb2b66d8, three calls can raise for one qube and nothing catches them. `oldvalue.is_running()` asks libvirt when qubesd has no cached state for the old net qube. `reload_connected_ips()` on the old or the new net qube raises `qubesdb.Error` (a RuntimeError subclass) when that net qube's QubesDB connection is gone while qubesd still counts it as running, and AttributeError when the connection was never made, because `untrusted_qdb` then returns None. Any of them stops the loop for the later qubes. #1044's queued first commit catches `QubesException` and `libvirtError` per qube, so a QubesDB error still stops the loop with #1044.

How it was seen: a scratch unit run in the CI container (uncommitted; PR-1042/r1044/scratch-window.py) made the old default net qube unknown to libvirt and failed its second lookup. On main the new default was stored and the loop stopped at `oldvalue.is_running()`. The QubesDB case was read from the code, not run.
