# PLAN: revision of QubesOS/qubes-app-linux-usb-proxy#65 for ben-grande's review of 17 Dec

Writer: Claude Opus 5.5 (this lane). PR head read: 227e4ad (tree 30078581), base main 9d4e53d.

## Problem
ben-grande asks to drop the cache entry on any exception, not only `CalledProcessError` (`run_service` raises `QubesVMNotRunningError` for a paused qube), and not to change the cache before the attach or detach is really made, while still avoiding duplicated events. He also allows squashing the first two commits. At 227e4ad the handlers set the cache before the qrexec call and undo it only for `CalledProcessError`: attaching to a paused qube leaves the device listed as attached, and detaching from a paused backend hides a device that is still attached and can't be detached any more.

## Why the cache was set before the call (evidence)
- `src/usb-export` (backend) writes `connected-to` to QubesDB as soon as it hands the socket to the kernel; `src/usb-import` (frontend) waits for the vhci port and only then lets `qubes.USBAttach` exit. So the QubesDB watch normally fires while dom0 still awaits the call.
- `utils.device_list_change` (core-admin `qubes/ext/utils.py`) fires `device-attach` for a change it sees, and `DeviceCollection.attach` fires `device-attach` again after the `device-pre-attach` handler returns (`qubes/devices.py`). Same for detach.
- marmarek's a505ce71 (2019) set the cache first to hide the change from the watch.

## Options
A. (proposed) Set the cache entry after the call succeeds. Before the call, add `(backend name, port id)` to a set on the extension; remove it in `finally`. While it is there, `on_qdb_change` keeps that port's cached value, so the watch sends no event and the caller's event is the only one. Any exception skips the update, so there is nothing to undo. Parent commit to fix commit: +19/-8 lines.
B. Keep setting the cache before the call and undo it in `finally` unless the call succeeded. Smaller (about +4/-2), answers the two "any exception" comments, but keeps what ben says he doesn't like.
C. Set the cache after the call with no guard: every attach sends `device-attach` twice (watch during the call, then the caller). Rejected: ben asked to avoid duplicated events.
D. Defer all QubesDB processing of the backend while a call runs, then replay it. More code, and it delays events of the backend's other ports. Rejected.

Maintainer preference: ben wrote the cache code (fbe494a) and asked for both properties (r4959935515, r4959885534), so A is the only option that does what he asked. State lives on the extension object as `devices_cache` and `autoattach_locks` already do; the handlers keep their structure (the existing `try` gains a `finally`, no re-indented blocks).

## Commits (ben allows squashing 1 and 2)
1. `q-dev: list attachments from the cache again`: fbe494a back with the backend in the listed Port. Same tree as d9ca1b0 (226df638), now one commit authored by us that names fbe494a and Ben Grande. `QubesOS/qubes-issues#11379` as a bare reference, not `Fixes`: the issue is closed, and this commit never had the bug.
2. `q-dev: update the cache after attach or detach succeeds`: option A. It replaces "undo the cache update when attach or detach fails".
3. `q-dev: add tests for attachments listed from the cache`: test_031 (detach goes to the backend), test_032 and test_033 each with a failed call and a paused qube, and test_034 (QubesDB changes during the attach and detach calls: no event from the watch, and the cache changes only after each call).
Prototype results: TC_30 15/15/19 per commit; commit 1 plus the tests: 5 failures; commit 3 without the hold in `on_qdb_change`: test_034 fails. CI's mypy command is clean, and black proposes the same 12 lines on main and on the branch.

## Known limit, left as is
If a device is unplugged during a call that still succeeds, the handler writes an entry for a port QubesDB no longer has. The next QubesDB change of that backend removes it and sends the detach event. That needs a successful attach of a device that is gone, so I don't add code for it.

## Text
- PR body: written again from FACTS.md by prose_writer.py, then a cut-only round. The title stays `q-dev: list attachments from the cache again [bug:mid]`.
- One reply in each of ben's threads: r4959885534 (attach, any exception), r4959889468 (detach, same), r4959935515 (duplicated events). Each comes from prose_writer.py --kind reply, then a cut-only reply round. No top-level comment for the review body: the force-push shows the squash.

## End to end (perf3bm, KSM off, under /root/e2e/LOCK)
Packages: stock 4.3.6 (signed), PR head 227e4ad, new head, new head without the hold. Two throwaway AppVMs (backend with a dummy_hcd stick, frontend). Cases: A to D from the earlier proof (attach and detach, qubesd restart, failed attach, failed detach); E: frontend paused, attach fails, not listed, then works after unpause; F: backend paused, detach fails, still listed, then works after unpause; G: 5 attach and detach cycles while an admin.Events listener counts `device-attach:usb` and `device-detach:usb` per operation.

## Questions for the critic
1. Is A the smallest design that gives both properties? Does it leave a duplicate event or a stale entry in a sequence a user can hit?
2. Is the commit layout right (tests last, the squash as ben allowed)?
3. Should the review body get its own top-level reply?
