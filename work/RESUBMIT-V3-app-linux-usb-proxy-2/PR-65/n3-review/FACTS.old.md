# FACTS: QubesOS/qubes-app-linux-usb-proxy#65, revision after ben-grande's review of 17 Dec 2026

Title (unchanged): q-dev: list attachments from the cache again [bug:mid]. A functional bug with no security claim.
Readers: ben-grande (who wrote fbe494a and reviewed this PR) and marmarek. They know the device API and the cache; don't explain Qubes basics.
Placement tags: [V] visible text, [T] the bold "Testing and verification" fold, [F] the plain trace folds below it, [P] the proof page only.

## Context (at most one clause visible)
- [V] fbe494a "Query attachments from cache" (Ben Grande, merged with #58) made dom0 list a qube's attached USB devices from the extension's cache. marmarek reverted it on main in 9d4e53d. This PR brings it back with fixes.
- [P] ben-grande reviewed the commits on 17 Dec, asked for the two changes below, and allowed squashing the first two commits "so if something happens, Marek has to revert a single commit".

## What was wrong
- [V] The Port of each cached attachment named the frontend qube as its backend. So `qvm-usb detach` looked for the device in the frontend and failed, and dom0 read the device description from the frontend's QubesDB. This is QubesOS/qubes-issues#11379.
- [V] The attach and detach handlers set the cache entry before calling the qrexec service. That was only there so the QubesDB watch would not send a second device-attach or device-detach event during the call. A failed call left the wrong entry. Once attached devices are listed from the cache, the user sees it, as shown on the PR head before this revision, 227e4ad:
  - after an attach to a paused qube fails, the device is listed as attached anyway; after unpausing, attach is refused as "already attached";
  - after a detach from a paused backend fails, the still attached device is no longer listed; after unpausing, detach is refused as "not attached".
- [V, one clause at most] On main the same wrong entry makes the next QubesDB change send a stray attach or detach event.

## What the three commits do (behaviour terms)
- [V] "q-dev: update the cache after attach or detach succeeds": the handlers set the cache entry only after the call succeeds, so any exception leaves it as it was, a paused qube included.
  - While a call runs, the QubesDB watch holds back attachment changes of that port, so only the caller reports a successful attach or detach.
  - When the call ends, changes held back meanwhile go through the usual comparison. This reports a device that a failed call still detached, or that was unplugged during the call.
  - A second attach or detach of a port is refused while one runs.
- [V] "q-dev: list attachments from the cache again": fbe494a with the backend fixed in the listed Port, in one commit so it can be reverted alone.
- [V, one clause] "q-dev: add tests for attachments listed from the cache": tests in TC_30_USBProxy_core3.
- [V or T] Why the hold: the backend writes the attachment to QubesDB before the frontend's attach call ends, so the QubesDB watch usually runs during the call. Without the hold, every attach is reported twice. Shown live: 5 attach and detach cycles gave 10 device-attach events without the hold, and 5 with this branch.

## Verification
- [T] Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6, qubes-core-dom0-4.3.53). Two temporary app qubes from the Fedora 44 template ran the 4.3.6 VM package. The backend had a USB stick made with dummy_hcd. The dom0 package was built from the repository's spec, for the PR head before this revision (227e4ad), for this branch, and for this branch without the QubesDB hold. The signed stock 4.3.6 package was the reference.
- [T] Results (stock 4.3.6 / PR head 227e4ad / this branch):
  - attach to a paused qube, then unpause and attach: not listed, attach works / listed as attached, attach refused as already attached / not listed, attach works
  - detach from a paused backend, then unpause and detach: still listed, detach works / no longer listed, detach refused as not attached and the stick stays in the qube / still listed, detach works
  - 5 attach and detach cycles, events the frontend gets: 5 + 5 / 5 + 5 / 5 + 5 (without the hold: 10 + 5)
  - a detach that disconnects the stick and then fails: no detach event / 1 / 1
  - two detaches at once: the second fails in the backend / the first is refused as not attached / the second is refused as already being attached or detached
- [T] Normal use (attach and detach, detach after a qubesd restart, failed attach, failed detach): same as stock 4.3.6 on all four packages.
- [T] Unit tests: 22 pass on the branch, and each commit passes on its own (15, 15, 22). With these tests, the PR head 227e4ad fails the two paused cases, the no-event test and the failed-detach-after-change test. Taking out the hold, the comparison after the call or the one-call-per-port check makes its tests fail. The CI's mypy command finds no issues.
- [T] Not tested: one backend and one device, no Devices widget, unplug during a call only in unit tests.
- [T, limit] An attach that starts in the milliseconds between a plug and the QubesDB watch still sends one extra device-attach, as before.
- [T] Proof page, with all logs, scripts and the commits as patches: PROOF_URL

## Decisive lines for the plain folds [F] (quote these; qubes by role: sys-usb is the backend, work the frontend)
Fold "PR head before this revision (227e4ad)":
```
$ qvm-pause work
$ qvm-usb attach work sys-usb:1-1
Error: Domain 'work' is paused
$ qvm-usb list sys-usb
sys-usb:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  work (attached)
$ qvm-unpause work
$ qvm-usb attach work sys-usb:1-1
Error: "'device sys-usb:1-1:1d6b:0104:V3-0001:u080650 of class usb already attached to work'"
--- detach while sys-usb is paused, then after unpausing it
Error: Domain 'sys-usb' is paused
Error: "'usb device 1-1 not attached to work'"
```
Fold "This branch":
```
$ qvm-pause work
$ qvm-usb attach work sys-usb:1-1
Error: Domain 'work' is paused
$ qvm-unpause work
$ qvm-usb attach work sys-usb:1-1
rc=0
--- detach while sys-usb is paused, then after unpausing it
Error: Domain 'sys-usb' is paused
sys-usb:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  work (attached)
rc=0
--- 5 attach and detach cycles, events of work
counted: device-attach:usb 5, device-detach:usb 5
--- the same without the QubesDB hold
counted: device-attach:usb 10, device-detach:usb 5
--- two detaches at once
second: rc=1 Error: Device sys-usb:1-1 is already being attached or detached
```
Fold "Unit tests":
```
$ python3 -m unittest -v qubesusbproxy.tests.TC_30_USBProxy_core3
--- this branch
Ran 22 tests
OK
--- PR head 227e4ad with these tests
FAIL: test_032_failed_attach_not_listed (error='QubesVMNotRunningError')
FAIL: test_033_failed_detach_still_listed (error='QubesVMNotRunningError')
FAIL: test_034_no_event_from_qubesdb_during_call
FAIL: test_035_failed_detach_after_qubesdb_change
FAILED (failures=4)
```

## Trailer (last lines)
Related to QubesOS/qubes-issues#11379
(The lane adds the one-sentence AI disclosure after it. Don't write one.)
