This restores fbe494a, reverted by 9d4e53d, with two fixes.

Each cached Port named the frontend as its backend. So `qvm-usb detach` looked for the device in the frontend and failed, and dom0 read the device description from the frontend's QubesDB. This is QubesOS/qubes-issues#11379.

The attach and detach handlers updated the cache before calling qrexec to prevent duplicate events from the QubesDB watch. Failed calls left incorrect entries visible in the listing:

- If an attach to a paused qube fails, the device is listed as attached anyway. After unpausing, attach is refused as "already attached".
- If a detach from a paused backend fails, the device is still attached but no longer listed. After unpausing, detach is refused as "not attached".

- Update the cache only after attach or detach succeeds. During the call, the QubesDB watch defers changes to that port so only the caller reports the attach or detach. After the call, the usual comparison reports a detach once even if the call failed after detaching the device. Concurrent attaches or detaches on the same port are refused.
- Restore fbe494a with the correct backend in the listed Port, in one commit so it can be reverted separately.
- Add tests for cached attachment listings to TC_30_USBProxy_core3.

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I compared stock 4.3.6 with builds of 227e4ad, this branch and this branch without the QubesDB hold, using two temporary app qubes and a dummy_hcd USB stick. On 227e4ad both paused cases failed as described, while this branch behaves as stock there and in normal attach, detach, qubesd restart and failed-call cases. Five attach and detach cycles sent 5 device-attach and 5 device-detach events to the frontend, and 10 device-attach events without the hold. All 22 unit tests pass, each commit passes on its own, and 227e4ad fails four of the new tests. I didn't test more than one backend or device, the Devices widget, or an unplug during a call outside the unit tests.

Full logs, scripts and the commits as patches: PROOF_URL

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

Written with AI assistance: Claude Opus 5.5 wrote the code and this text and ran the tests on Qubes OS, and GPT 6.3 Astra reviewed both, with nothing checked by hand.
