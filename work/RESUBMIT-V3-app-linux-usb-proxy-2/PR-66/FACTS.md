# FACTS for QubesOS/qubes-app-linux-usb-proxy#66 (body rewrite; code unchanged)

Title (unchanged): q-dev: treat a malformed USB interfaces value as unknown [bug:mid]

## Symptom
If a USB qube (for example a broken or compromised sys-usb) writes an `interfaces` value with a non-hex character to
its QubesDB entry for a device, `qvm-usb list` in dom0 fails with "Error: Failed to list 'usb' devices, this device type
either does not exist or you do not have access to it.", and every qube that has a USB assignment from that backend
fails to start ("Error: Got empty response from qubesd"; dom0 journal: "Start failed: Invalid characters in interface
encoding"). It stays like that until the USB qube writes a valid value again or is restarted.

## Who is affected, when
Users with a USB qube whose QubesDB device entry carries a malformed interfaces value. The agent reports udev's
`ID_USB_INTERFACES`, six lower-case hex digits per interface, for example `:030101:`; dom0 treats backend data as
untrusted. Reported by librootorg in QubesOS/qubes-issues#11339.

## Cause
dom0 passes each interface through `_sanitize()` with hex digits allowed. `_sanitize()` replaces any other character
with `_`, and `DeviceInterface()` then raises `ProtocolError` for the `_`. Nothing catches it, so the listing fails, and
so does the auto-attach on qube start.

## The change
Any nonempty interface code that isn't exactly six lower-case hex digits is treated as the unknown interface
(`?******`), so the device is still listed and the qube still starts. Valid interfaces of the same device are kept.
(The check is a regex next to the module's other untrusted-input regexes; the diff shows that, the text needn't.)

## Why this design (a maintainer may ask, since the issue suggested another fix)
The issue suggests catching `ProtocolError` around the existing call. The regex check gives the same result for non-hex
values and is about the same size. It also checks the length, which catching the error would not: today an over-long
value makes the client print "Invalid length of interfaces" and lose the device's vendor and product names (shown on
the proof page for `:03010100:` with stock 4.3.6).

## Behaviour change beyond the reported bug (one visible clause)
Short (`:0301:`) and upper-case (`:E00101:`) codes, which `DeviceInterface` pads or accepts today, now become `?******`
too, like over-long and non-hex ones. The agent never writes them. The test covers all four.

## Verification (goes in the bold Testing and verification fold, never in visible text)
- Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6), dom0 package `qubes-usb-proxy-dom0-4.3.6-1` (stock, signed) and the
  same package rebuilt from tag `v4.3.6` with this change's 12 code lines. The patched run also installed rebuilt
  qubes-core-dom0 and qubes-core-admin-client packages carrying two unrelated fixes (block devices, one line in storage
  pool parsing); they don't touch USB code (diffs on the addendum page). The backend is a throwaway qube that writes the
  QubesDB entries by hand with `qubesdb-write`.
- Before (stock): with `:zz0101:`, `qvm-usb list` fails and `qvm-start` of the qube with the assignment fails; the qube
  stays Halted.
- After (patched): the device is listed as `?******: Manuf Serial1` and the qube starts.
- Normal use, both packages: with a well-formed `:030101:` value the device is listed as `Keyboard: Manuf Serial1`, and
  the qube with the assignment starts.
- Unit test: the new test fails on unpatched main with `ProtocolError`; `TC_30_USBProxy_core3` passes 16/16 with the change
  (proof page). Each commit passes on its own (fix commit 15 OK, with the test 16 OK), against unpatched upstream
  qubes-core-admin (addendum page).
- Untested: attaching a physical USB device. The entries were written by hand, and the attach fails in both runs
  because no device is behind them; listing and qube start are what the bug is about.
- Proof page (full logs, build script, RPM checksums):
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md
- Addendum page (per-commit unit runs, the other two rebuilt packages): ADDENDUM_URL (the publisher replaces it with the
  permalink of proofs/QubesOS__qubes-app-linux-usb-proxy__66-commit-split/README.md)

## Decisive lines: one plain fold per run, below the Testing fold
The qubes are shown by role: `test-usb` is the backend, `test-front` the qube with the assignment (on the proof page
they are e2e-u2v-usb and e2e-u2v-fe). Quote these lines, nothing more.

Fold "Stock qubes-usb-proxy-dom0 4.3.6":
```
[test-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':030101:'
$ qvm-usb list test-usb
test-usb:1-1  Keyboard: Manuf Serial1
[test-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':zz0101:'
$ qvm-usb list
Error: Failed to list 'usb' devices, this device type either does not exist or you do not have access to it.
$ qvm-start test-front
Error: Got empty response from qubesd. See journalctl in dom0 for details.
qubesd: ERROR: vm.test-front: Start failed: Invalid characters in interface encoding
```

Fold "With this change":
```
[test-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':030101:'
$ qvm-usb list test-usb
test-usb:1-1  Keyboard: Manuf Serial1
[test-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':zz0101:'
$ qvm-usb list
test-usb:1-1  ?******: Manuf Serial1
$ qvm-start test-front
[exit 0]
```

Fold "Unit test":
```
--- new test on unpatched main 4591e95
$ python3 -m unittest -v qubesusbproxy.tests -k test_090
qubes.exc.ProtocolError: Invalid characters in interface encoding
FAIL: qubesusbproxy.tests/TC_30_USBProxy_core3/test_090_invalid_interfaces

--- with this change
$ python3 -m unittest qubesusbproxy.tests.TC_30_USBProxy_core3
Ran 16 tests in 0.638s
OK
```

## References (last lines of the body, before the disclosure)
Fixes QubesOS/qubes-issues#11339

## Commits
1. q-dev: treat a malformed USB interfaces value as unknown (the fix)
2. q-dev: test malformed USB interfaces values (the test, which needs the fix)
