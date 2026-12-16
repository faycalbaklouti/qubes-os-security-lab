# FACTS: QubesOS/qubes-video-companion#49

Title: `Ignore malformed webcam parent and format entries [bug:low]` (the fix commit's subject plus the tag; the old title was `core3ext: handle malformed QubesDB parent and format data [bug:low]`).
Kind: bug, low. No security claim: the demonstrated effect is denial of service (dom0 can't list the qube's webcams, and an attach that reads its formats fails), which Qubes OS doesn't classify as security. qubesd keeps running.

## Symptom

`qvm-device webcam list` in dom0 fails with "Failed to list 'webcam' devices" when a qube that offers webcams publishes a malformed webcam entry in its own QubesDB. qubesd logs an unhandled exception. Three values do it: a parent that points back to the webcam itself, a parent without a colon, and a format with non-ASCII bytes.

## Who and when

Only a qube whose QubesDB webcam entries are malformed, which the udev handler shipped in this repository never writes. So in practice a broken or compromised webcam qube. While such an entry exists, dom0 can't list any webcam of that qube.

## Cause

`_get_parent_device()` splits the parent on a colon after a lossy sanitize step. A value without a colon fails to unpack (`ValueError`). A value like `webcam:<itself>` makes the lookup build the same webcam again, until `RecursionError`. The `formats` property decodes each format with `errors="strict"`, so a non-ASCII byte raises `UnicodeDecodeError` before the existing format check runs.

## The change

- The parent is matched in full against the USB port names the kernel uses (bus number, dash, port path of numbers separated by dots, bounded in length) before it is decoded. Anything else is ignored, as an empty parent already is, and the webcam is listed without parent details. The udev handler publishes only USB parents, and a USB device has no parent, so the lookup can't recurse. The pattern mirrors the USB extension's own port grammar, and its bounds keep the QubesDB path the USB extension builds below its 64-byte limit.
- Formats are decoded with `errors="replace"`, so the existing format check and its "Invalid format" warning reject a non-ASCII value. The valid formats next to it stay listed.
- The sanitize helper and its `string` import are removed, because nothing else uses them.
- A second commit adds an integration test to the existing `TC_00_QVCTest` class. It writes the three values in the started source qube's QubesDB, lists the webcams, and checks that both bad-parent webcams are listed as plain "Camera" and that only the valid format stays. It comes after the fix because it needs the fix.

## Why this design (only if a maintainer asks)

It validates once where the value enters, with the file's own idiom (full-match bytes regex, then decode, as for `connected-to`), and keeps one place that rejects a format. No warning for a bad parent: the parent lookup repeats while it finds nothing, so a warning would be logged several times per listing.

## Verification (for the testing fold)

- Where: Qubes OS 4.3.2 on 16 Dec (`qubes-core-dom0` 4.3.53, nested lab, KSM off). `qubes-video-companion-dom0` was built from the spec in a Fedora 41 container, from `main` plus the test commit (stock) and from this branch, and installed in dom0 in three arms: stock, branch, stock again, with qubesd restarted after each install. The package wasn't installed before and was removed afterwards.
- How: root in a throwaway backend qube wrote each case alone into its QubesDB with `qubesdb-write`, as a broken or compromised webcam qube could. After each, `qvm-device webcam list` and qubesd's `admin.vm.device.webcam.Available` answer and journal were read.
- Before (stock, arms 1 and 3 the same): the controls list (no parent; parent `usb:2-1` with that USB device present, shown as "Logitech, Inc. Webcam C270"). `webcam:dev-video0` (itself), `nocolon`, `usb:` plus 60 digits and the mixed formats (`640x480x30`, `\377\376640x480x30`, `320x240x15`) each make the listing fail with "Failed to list 'webcam' devices", with `RecursionError` (46 tracebacks), `ValueError`, `qubesdb.Error` and `UnicodeDecodeError` in qubesd's journal.
- After (branch, arm 2): all six cases list with 0 tracebacks. The `usb:2-1` control still shows "Logitech, Inc. Webcam C270". The three bad parents list as plain "Camera". The formats answer is exactly `640x480x30 320x240x15`, with an "Invalid format" warning.
- The 60-digit USB parent is a fourth way to break the listing on stock (the QubesDB path the USB extension builds is longer than QubesDB allows). The fix handles it the same way.
- Integration test (new `test_023`): the openQA-style run with qubesd stopped couldn't start its test qubes on this lab (see the next line). So the shipped test method, unchanged from the installed `qvctests` package, was run in-process against the installed extension in dom0, with a thin stand-in for the framework's source qube (its `run()` goes through `qvm-run`). Result in three arms: stock `ERROR: RecursionError: maximum recursion depth exceeded`, branch `PASS`, stock again the same `RecursionError`. The framework's own setUp (creating the qubes, the QVC feature check) was not exercised.
- Not completed: the existing `test_021`/`test_022` (attach through `qvm-device`, with the `vivid` virtual webcam) errored on this lab because its test qubes didn't boot within 600 s ("Cannot connect to 'test-inst-view' qrexec agent for 600 seconds"). So attaching was not re-tested; the change doesn't touch the attach path or `format_re`.
- CI: shellcheck and pylint (the repository's CI commands) pass on `main` and on each commit (shellcheck exit 0, pylint 10.00/10). These numbers are on the proof page (`ci-lint.log`).
- Proof page: PROOF_URL (full logs, scripts, patches).

Decisive lines, one fold per run (backend qube shown as `<webcam-qube>`):

Fold 1, stock:
```text
[parent webcam:dev-video0 (itself)] qvm-device webcam list -> exit 1
    Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.
[parent webcam:dev-video0 (itself)] qubesd journal: 46 tracebacks; 46 RecursionError: maximum recursio
[parent without colon] qubesd journal: 2 tracebacks; 2 ValueError
[parent usb:<60 digits>] qubesd journal: 2 tracebacks; 2 qubesdb.Error: (0, 'Error')
[formats 640x480x30, \377\376640x480x30, 320x240x15] qubesd journal: 2 tracebacks; 2 UnicodeDecodeError: 'ascii' codec ca
```

Fold 2, this branch:
```text
[parent usb:2-1 present (control)] <webcam-qube>:dev-video0  Camera: Logitech, Inc. Webcam C270
[parent webcam:dev-video0 (itself)] qvm-device webcam list -> exit 0
    <webcam-qube>:dev-video0  Camera: unknown vendor Camera
[parent without colon] qvm-device webcam list -> exit 0
[parent usb:<60 digits>] qvm-device webcam list -> exit 0
[formats 640x480x30, \377\376640x480x30, 320x240x15] admin.vm.device.webcam.Available: _formats='640x480x30 320x240x15'
(each case: qubesd journal: 0 tracebacks)
```

Fold 3, the new test (`test_023`, run in-process):
```text
######## arm 1: stock
   test_023_webcam_malformed_qubesdb: ERROR: RecursionError: maximum recursion depth exceeded
######## arm 2: this branch
   test_023_webcam_malformed_qubesdb: PASS
######## arm 3: stock
   test_023_webcam_malformed_qubesdb: ERROR: RecursionError: maximum recursion depth exceeded
```

## Limits

- No physical webcam: the malformed values are written with `qubesdb-write` in a throwaway qube, where a real camera's entries would come from the udev handler.
- Attaching a webcam (`test_021`, `test_022`) was not re-run: this lab couldn't boot the test framework's qubes. The change doesn't touch the attach path or the format check of attach options.

## References

Fixes QubesOS/qubes-issues#11381.
