A qube that offers webcams can make `qvm-device webcam list` in dom0 fail with "Failed to list 'webcam' devices" by publishing a malformed webcam entry in its own QubesDB. The udev handler here never writes such entries, so in practice this takes a broken or compromised webcam qube. While the entry exists, dom0 can't list any webcam of that qube. Three values do it: a parent that points back to the webcam itself, a parent without a colon, and a format with non-ASCII bytes. Each leaves an unhandled exception in the qubesd journal.

A parent must now fully match a USB port name, such as `usb:2-1`, before it is decoded. Anything else is ignored, as an empty parent already is, and the webcam is listed without parent details. The udev handler publishes only USB parents, and a USB device has no parent, so the lookup can't recurse. The length bounds also keep the QubesDB path that the USB extension builds under its 64-byte limit. Without them, a 60-digit USB parent breaks the listing too. A bad parent isn't logged, because the lookup repeats during a listing and would log the same warning several times.

Formats are decoded with `errors="replace"`. A non-ASCII format now gets the existing "Invalid format" warning, and the valid formats next to it stay listed. The sanitize helper is removed because nothing else uses it.

The second commit adds `test_023` to `TC_00_QVCTest`. It writes the three values in the source qube's QubesDB and checks the listing.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53). I installed `qubes-video-companion-dom0` built from `main`, then from this branch, then from `main` again. In each round, root in a throwaway qube wrote each value into its QubesDB with `qubesdb-write`, and I ran `qvm-device webcam list`. On `main`, each of the three values and the 60-digit USB parent made the listing fail with a traceback in qubesd's journal. With this branch every case listed with no traceback: a `usb:2-1` parent still shows "Logitech, Inc. Webcam C270", the bad parents show as plain "Camera", and only the valid formats `640x480x30 320x240x15` remain.

The new test fails with `RecursionError` on `main` and passes on this branch. The lab couldn't boot the test framework's qubes, so I ran the test method in-process in dom0 with a stand-in for the source qube. For the same reason I didn't re-run the attach tests (`test_021`, `test_022`), and this change doesn't touch attaching. I had no physical webcam. Full logs: PROOF_URL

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
