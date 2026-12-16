A webcam qube can make `qvm-device webcam list` in dom0 fail with "Failed to list 'webcam' devices" by publishing a malformed webcam entry in its own QubesDB. The udev handler never writes such entries, so this normally requires a broken or compromised webcam qube. Until the entry is removed, dom0 can't list that qube's webcams. Three values do it: a parent pointing to the webcam itself, a parent without a colon, and a format with non-ASCII bytes. Each logs an unhandled exception in qubesd's journal.

A parent must now fully match a USB port name, such as `usb:2-1`, before it is decoded. Invalid parents are treated like empty ones: the webcam is listed without parent details. The udev handler publishes only USB parents, and a USB device has no parent, so the lookup can't recurse. The length bounds keep the USB extension's QubesDB path below 64 bytes. Without them, a 60-digit USB parent breaks the listing too. Bad parents are ignored silently to avoid repeated warnings during a listing.

Formats are decoded with `errors="replace"`. Non-ASCII formats now trigger the existing "Invalid format" warning. Valid formats stay listed.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53). I installed `qubes-video-companion-dom0` built from `main`, then from this branch, then from `main` again. In each round, root in a throwaway qube wrote each value into its QubesDB with `qubesdb-write`, and I ran `qvm-device webcam list`. On `main`, all four malformed entries broke the listing and left tracebacks in qubesd's journal. With this branch every case listed with no traceback: a `usb:2-1` parent still shows "Logitech, Inc. Webcam C270", the bad parents show as plain "Camera", and only the valid formats `640x480x30 320x240x15` remain.

The new test fails with `RecursionError` on `main` and passes on this branch. The lab couldn't boot the test framework's qubes, so I ran the test method in-process in dom0 with a stand-in for the source qube. This also prevented re-running the attach tests (`test_021`, `test_022`), which this change doesn't touch. I had no physical webcam. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2fb29636b5831c8ab1f72f68e1d9c8a67058978/proofs/QubesOS__qubes-video-companion__49/README.md

</details>

<details><summary>main</summary>

```text
[parent webcam:dev-video0 (itself)] qvm-device webcam list -> exit 1
    Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.
[parent webcam:dev-video0 (itself)] qubesd journal: 46 tracebacks; 46 RecursionError: maximum recursio
[parent without colon] qubesd journal: 2 tracebacks; 2 ValueError
[parent usb:<60 digits>] qubesd journal: 2 tracebacks; 2 qubesdb.Error: (0, 'Error')
[formats 640x480x30, \377\376640x480x30, 320x240x15] qubesd journal: 2 tracebacks; 2 UnicodeDecodeError: 'ascii' codec ca
```

</details>

<details><summary>This branch</summary>

```text
[parent usb:2-1 present (control)] <webcam-qube>:dev-video0  Camera: Logitech, Inc. Webcam C270
[parent webcam:dev-video0 (itself)] qvm-device webcam list -> exit 0
    <webcam-qube>:dev-video0  Camera: unknown vendor Camera
[parent without colon] qvm-device webcam list -> exit 0
[parent usb:<60 digits>] qvm-device webcam list -> exit 0
[formats 640x480x30, \377\376640x480x30, 320x240x15] admin.vm.device.webcam.Available: _formats='640x480x30 320x240x15'
(each case: qubesd journal: 0 tracebacks)
```

</details>

<details><summary>The new test, in-process</summary>

```text
######## arm 1: main
   test_023_webcam_malformed_qubesdb: ERROR: RecursionError: maximum recursion depth exceeded
######## arm 2: this branch
   test_023_webcam_malformed_qubesdb: PASS
######## arm 3: main
   test_023_webcam_malformed_qubesdb: ERROR: RecursionError: maximum recursion depth exceeded
```

</details>

Fixes QubesOS/qubes-issues#11381

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and the CI lint in containers, with nothing checked by hand.
