# ben-grande's review of QubesOS/qubes-app-linux-usb-proxy#65, 17 Dec 2026 (verbatim)

Review 6388377284 body (09:30 UTC): "I have reviewed the commits. It is fine to squash the first and second commits together, so if something happens, Marek has to revert a single commit."

r4959885534 on qubesusbproxy/core3ext.py line 717 (commit 1408a04, attach handler, the except CalledProcessError branch): "Invalidate the cache in any exception that happens. `QubesVM.run_service` can raise `QubesVMNotRunningError` if domain is paused."

r4959889468 on line 756 (detach handler): link to r4959885534 (same comment).

r4959935515 on line 698 (the "update the cache before the call, to avoid sending duplicated events" lines): "I don't like that the cache changed before the attach/detach is really made. Can you avoid the duplicated events?"

Earlier: ben's review 6376499969 (16 Dec) said it is fine to continue on #65; marmarek (16 Dec) offered #65 as the fix if ben wants to restore the cache.

# Plan (revised after round 1)
# PLAN: revision of QubesOS/qubes-app-linux-usb-proxy#65 for ben-grande's review of 17 Dec

Writer: Claude Opus 5.5 (this lane). PR head read: 227e4ad (tree 30078581), base main 9d4e53d. Revised after plan round 1 (RESPONSES.md there).

## Problem
ben-grande asks to drop the cache entry on any exception, not only `CalledProcessError`: `run_service` raises `QubesVMNotRunningError` for a paused qube. He also asks not to change the cache before the attach or detach is really made, while still avoiding duplicated events, and allows squashing the first two commits. At 227e4ad, attaching to a paused qube leaves the device listed as attached. Detaching from a paused backend hides a device that is still attached, and it can't be detached any more.

## Why the cache was set before the call (evidence)
- `src/usb-export` (backend) writes `connected-to` to QubesDB as soon as it hands the socket to the kernel. `src/usb-import` (frontend) waits for the vhci port and only then lets `qubes.USBAttach` exit. So on attach, the QubesDB watch usually runs while dom0 still awaits the call.
- `utils.device_list_change` (core-admin) sends `device-attach` for a change it sees, and `DeviceCollection.attach` sends `device-attach` after the `device-pre-attach` handler returns. Detach works the same way. On detach, `qubes.USBDetach` can also fail after it has disconnected the device: unbind, reset and reprobe each `exit 1`.
- marmarek's a505ce71 (2019) set the cache first, to hide the change from the watch.

## Options
A. (chosen, revised) Set the cache entry after the call succeeds. While a call runs, `on_qdb_change` keeps that port's cached value, even if the port is gone, so the watch skips that port's attach or detach event. It also notes that it held something back. When the call ends, `_release_port` runs the comparison once more if something was held back, so a removal, or a change made by a call that failed, is reported once through `utils.device_list_change`. `_hold_port` refuses a second attach or detach of a port while one runs. Fix commit: +41/-8.
B. Keep setting the cache before the call and undo it in `finally` on failure. Smaller, but it keeps what ben says he doesn't like.
C. Set the cache after the call with no hold: attach sends two events whenever the watch runs first (the usual order). Rejected: ben asked to avoid duplicated events.
D. Defer all QubesDB processing of the backend during a call. More code, and it delays its other ports. Rejected.

Maintainer preference: ben wrote the cache (fbe494a) and asked for both properties (r4959935515, r4959885534). "Invalidate the cache in any exception" fits re-reading QubesDB on failure better than a blind rollback. State stays on the extension next to `devices_cache` and `autoattach_locks`. The handlers keep their structure: the existing `try` gains `else` and `finally`, with no re-indented blocks.

## Commits (ben allows squashing the old first two)
1. `q-dev: update the cache after attach or detach succeeds`: option A, on main. On main a failed call also leaves a wrong entry, and the next QubesDB change sends a stray detach or attach event.
2. `q-dev: list attachments from the cache again`: fbe494a with the backend in the listed Port, one commit authored by us that names fbe494a and Ben Grande. It can be reverted alone. `QubesOS/qubes-issues#11379` as a bare reference, since the issue is closed.
3. `q-dev: add tests for attachments listed from the cache`: 031 detach goes to the backend; 032 and 033 failed attach or detach, including a paused qube, with exact exception classes; 034 QubesDB changes during successful calls send no event and the cache changes after each call; 035 a failed detach after QubesDB showed the device detached sends one detach; 036 unplug during a detach is reported as one removal, with no recreated entry; 037 a second call on a busy port is refused.
Results: TC_30 15/15/22 per commit. On 227e4ad the tests fail at the two paused subtests, 034 and 035. Each piece fails its tests when removed: without the hold 034 and 036, without the re-run 035 and 036, without the refusal 037. mypy is clean, black proposes the same lines on main and on the branch, and style-check shape has 0 FAIL (WARN size 69 and test-ratio 118/30).

## Text
- Visible body: what broke (the backend named in the listed Port made detach fail, a failed or paused call left the listing wrong, and the cache was set early only to avoid duplicated events), what the commits do in behaviour terms, and that the second commit is fbe494a with the backend fix. No test narration.
- Bold "Testing and verification" fold: bare-metal Qubes OS 4.3.2 with two temporary app qubes and a dummy_hcd stick; the case table for stock 4.3.6, the PR head before this revision, and this branch; event counts; the untested scope (one backend and one device, no GUI widget, unplug only in unit tests); the proof link.
- Plain folds, decisive lines only: the paused cases before and after, the event counts with and without the hold, and the unit-test summary.
- Trailer: `Related to QubesOS/qubes-issues#11379`, then the one-sentence AI disclosure from the lane records. Title unchanged: `q-dev: list attachments from the cache again [bug:mid]`.
- Replies, one per thread: r4959885534 (attach, any exception), r4959889468 (detach), r4959935515 (duplicated events). Each from prose_writer.py --kind reply, with a cut-only reply round. No top-level comment.

## End to end (perf3bm, KSM off, under /root/e2e/LOCK)
Packages: stock 4.3.6 (signed), PR head 227e4ad, new head, new head without the hold. Two temporary app qubes, a backend with a dummy_hcd stick and a frontend. Cases: A attach and detach; B detach after a qubesd restart; C failed attach; D failed detach; E attach while the frontend is paused; F detach while the backend is paused; G 5 attach and detach cycles with an admin.Events listener counting events per frontend and port; H a detach that disconnects and then fails; I two detaches of one device at once.

## Decision (after round 1)
Option A as revised above, with the commit order 1-2-3. Code written by Claude Opus 5.5 in this lane; the listing commit's content is fbe494a (Ben Grande) plus the backend fix written by Claude Opus 5.5 in lane RESUBMIT-V3-app-linux-usb-proxy (transcript attempt-2/out.jsonl on aws2).
