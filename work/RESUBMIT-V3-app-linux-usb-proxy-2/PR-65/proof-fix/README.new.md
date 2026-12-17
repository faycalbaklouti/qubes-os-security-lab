# qubes-app-linux-usb-proxy#65: the attachment cache, updated only after attach or detach succeeds

This is the proof for the revision of [QubesOS/qubes-app-linux-usb-proxy#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) that answers ben-grande's review of 17 Dec 2026. He asked for two things. The cache entry should be dropped on any exception, because a paused qube raises `QubesVMNotRunningError`. And the cache shouldn't change before the attach or detach really happens, without bringing back duplicated events.

## The branch

| Commit | Tree | Change |
|---|---|---|
| `q-dev: update the cache after attach or detach succeeds` | `86a6ae6f` | The attach and detach handlers set the cache entry after the qrexec call succeeds. For a port already in the cache, the QubesDB watch defers attachment changes until the call ends. It then compares the attachments again. A second attach or detach of a port is refused while one runs. |
| `q-dev: list attachments from the cache again` | `f23d6ed8` | fbe494a by Ben Grande, reverted on main in 9d4e53d, with the backend fixed in the listed Port. |
| `q-dev: add tests for attachments listed from the cache` | `642897d8` | Tests 031 to 037 in `TC_30_USBProxy_core3`. |

The commits are in [branch-patches/](branch-patches/). Their hashes change when the commits are signed, but the trees don't.

## End to end on bare-metal Qubes OS 4.3.2

The host ran Xen 4.19.6 and `qubes-core-dom0-4.3.53`, all on one boot. The host state is in the first line of each log. Two temporary app qubes from the Fedora 44 template ran the 4.3.6 VM package. The backend qube has a USB mass-storage stick made with dummy_hcd and configfs ([e2e/gadget.sh](e2e/gadget.sh)). The other qube is the frontend.

dom0 ran the signed stock 4.3.6 package ([e2e/stock-sig.txt](e2e/stock-sig.txt)). It also ran three builds of the repository's spec, made in a Fedora 41 container ([build/](build/)). The first is the PR head before this revision, 227e4ad. The second is this branch, built from a commit with the final tree `642897d8`. The third is this branch without the QubesDB hold. [e2e/run-v4.sh](e2e/run-v4.sh) runs nine cases per package, and [e2e/all-v4.sh](e2e/all-v4.sh) swaps the packages under the lab lock. [e2e/events.py](e2e/events.py) records the attach and detach events that the frontend gets.

| Case | stock 4.3.6 | PR head 227e4ad | this branch | this branch without the hold |
|---|---|---|---|---|
| A attach, detach | works | works | works | works |
| B detach after a qubesd restart | works | works | works | works |
| C failed attach | not listed | not listed | not listed | not listed |
| D failed detach, then detach | still listed, then detached | still listed, then detached | still listed, then detached | still listed, then detached |
| E attach to a paused frontend, unpause, attach | not listed, then attached | listed as attached; the next attach is refused as already attached, and detach fails | not listed, then attached | not listed, then attached |
| F detach from a paused backend, unpause, detach | still listed, then detached | no longer listed; detach is refused as not attached, and the stick stays in the frontend | still listed, then detached | still listed, then detached |
| G 5 attach and detach cycles: attach / detach events the frontend gets | 5 / 5 | 5 / 5 | 5 / 5 | 10 / 5 |
| H detach that disconnects the stick and then fails | not listed, no detach event | not listed, 1 detach event | not listed, 1 detach event | not listed, 1 detach event |
| I two detaches at once | the second fails in the backend | the first is refused as not attached | the second is refused as already being attached or detached | the second is refused as already being attached or detached |

Logs: [e2e/v4-stock.txt](e2e/v4-stock.txt), [e2e/v4-pr65head.txt](e2e/v4-pr65head.txt), [e2e/v4-head.txt](e2e/v4-head.txt) and [e2e/v4-nohold.txt](e2e/v4-nohold.txt). The event logs of cases G, H and I are next to them. Each run ended with the stock package back, `rpm -V` clean and both qubes removed ([e2e/restore.txt](e2e/restore.txt), [e2e/swap-log.txt](e2e/swap-log.txt)).

Case G shows why the hold is there. The backend writes the attachment to QubesDB before the attach call in the frontend ends. Without the hold, the frontend got 10 attach events for 5 attaches.

Not covered: only one backend and one device were used, and the Devices widget wasn't used. The paused cases used `qvm-pause`. A failed attach was forced by moving `qubes.USBAttach` away in the frontend. A failed detach was forced by a `qubes.USBDetach` that exits 1, or that runs the real detach first and then exits 1. An unplug during a call was only tested in the unit tests. One gap is left. If the QubesDB watch first sees an uncached port during an attach, it can report the attachment. The caller then reports it again.

## Unit tests

[unit/SUMMARY.txt](unit/SUMMARY.txt) has `TC_30_USBProxy_core3` on a build host (Python 3.12.3), with the current qubes-core-admin and qubes-core-qrexec on the module path and no qube involved.

| Tree | Result |
|---|---|
| main 9d4e53d; each commit of the branch alone | 15; 15, 15 and 22 tests OK |
| PR head 227e4ad with this branch's tests | both paused subtests, 034 and 035 fail |
| branch without the QubesDB hold | 034 and 036 fail |
| branch without the comparison after the call | 035 and 036 fail |
| branch without the one-call-per-port check | 037 fails |

The CI's mypy command finds no issues on the branch ([unit/mypy.log](unit/mypy.log)).

Written with AI assistance: Claude Opus 5.5 adapted Ben Grande's `fbe494a`, wrote the remaining changes and this page, and ran the tests. Nothing was checked by hand.
