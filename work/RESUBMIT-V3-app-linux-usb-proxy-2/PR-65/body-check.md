fbe494a made dom0 list a qube's attached USB devices from the extension's cache, and 9d4e53d reverted it on main. This PR brings it back with two fixes.

The Port of each cached attachment named the frontend qube as its backend. As a result, `qvm-usb detach` looked for the device in the frontend and failed. Dom0 also read the device description from the frontend's QubesDB. This is QubesOS/qubes-issues#11379.

The attach and detach handlers also set the cache entry before calling the qrexec service. They did this only so the QubesDB watch would not send a second event during the call. When the call failed, the wrong entry stayed in the cache. Once attachments are listed from the cache, the user sees that entry:

- If an attach to a paused qube fails, the device is listed as attached anyway. After unpausing, attach is refused as "already attached".
- If a detach from a paused backend fails, the device is still attached but no longer listed. After unpausing, detach is refused as "not attached".

On main, the same wrong entry makes the next QubesDB change send a stray attach or detach event.

The three commits:

- "q-dev: update the cache after attach or detach succeeds" sets the cache entry only after the call succeeds, so a failed call leaves the entry as it was. While a call runs, the QubesDB watch holds back attachment changes of that port, so only the caller reports a successful attach or detach. The hold is needed because the backend writes the attachment to QubesDB before the frontend's attach call ends. Without the hold, every attach is reported twice. When the call ends, the changes held back meanwhile go through the usual comparison. This reports a device that a failed call still detached, or one that was unplugged during the call. A second attach or detach of a port is refused while one runs.
- "q-dev: list attachments from the cache again" is fbe494a with the backend fixed in the listed Port. It is one commit so it can be reverted alone.
- "q-dev: add tests for attachments listed from the cache" adds tests to TC_30_USBProxy_core3.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2 with two temporary app qubes running the 4.3.6 VM package. The backend had a USB stick made with dummy_hcd. I built the dom0 package for the PR head before this revision (227e4ad), for this branch, and for this branch without the QubesDB hold. The signed stock 4.3.6 package was the reference.

On 227e4ad, both paused cases above failed as described. On this branch, the device is listed as on stock 4.3.6, and the retry works. Five attach and detach cycles gave 5 device-attach and 5 device-detach events, as on stock. Without the hold they gave 10 device-attach events. A detach that disconnects the stick and then fails now sends one detach event, where stock sends none. A second detach started while the first runs is refused as already being attached or detached.

Normal attach and detach, detach after a qubesd restart, failed attach and failed detach behave as on stock 4.3.6 with all four packages.

22 unit tests pass, and each commit passes on its own. With these tests, 227e4ad fails four of them. Removing the hold, the comparison after the call or the one-call-per-port check makes its tests fail. The CI's mypy command finds no issues.

I didn't test more than one backend or device, or the Devices widget. I tested unplugging during a call only in unit tests. An attach that starts in the milliseconds between a plug and the QubesDB watch still sends one extra device-attach, as before.

Proof page with all logs, scripts and the commits as patches: PROOF_URL

</details>

<details><summary>PR head before this revision (227e4ad)</summary>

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

</details>

<details><summary>This branch</summary>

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

</details>

<details><summary>Unit tests</summary>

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

</details>

Related to QubesOS/qubes-issues#11379

Written with AI assistance: Claude Opus 5.5 wrote and tested the fixes and tests on Qubes OS, Claude Opus 5.5 drafted this text, and GPT 6.3 Astra reviewed both, with nothing checked by hand.
