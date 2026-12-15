# Evidence for the PR #66 decision (collected 15 Dec 2026, 13:40-13:55 UTC)

## Who wrote the code
The commit's code and test were written by lane EXP-U2-ver (Claude Fable 5.2, all 118 assistant messages; its mkpatch01.py applies exactly this hunk and test). EXP-U2-ver rejected the Gemini finder's patch (three repositories, DeviceInterface raising in more cases). EXP-U2-sub (Claude Opus 5.5) committed it unchanged ("The tree pushed equals the tested main patch byte for byte").

## Where the value comes from
qubes-linux-utils udev/udev-usb-add-change (main 3272160c) writes `"$QDB_KEY/interfaces" "$ID_USB_INTERFACES"`. systemd's usb_id builtin builds ID_USB_INTERFACES with `snprintf(if_str, 8, ":%02x%02x%02x", bInterfaceClass, bInterfaceSubClass, bInterfaceProtocol)` per interface (https://raw.githubusercontent.com/systemd/systemd/main/src/udev/udev-builtin-usb_id.c, dev_if_packed_info). A real value is therefore six lower-case hex digits per token.

## What core-admin does with each token (qubes/device_protocol.py, DeviceInterface.__init__, main fb2b66d8)
- shorter than 6: padded with "*" (accepted)
- non-hex (including the "_" that _sanitize() puts in): ProtocolError (the reported crash)
- upper-case hex: accepted, but the category lookup compares against lower-case patterns
- longer than 6: prints "is too long" to stderr and keeps it; qvm-usb then rejects the encoded length on the client side (12 Dec trace: "Invalid length of interfaces='u03010100' (is 9, expected multiple of 7)", description lost)

## Unit tests, three arms (aws4 lab dom0, boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a, qubes-core-dom0-4.3.53 installed)
```
===== A1 PR66 new test on main (expect FAIL): tree=main-t090 core-admin=installed
$ cd main-t090 && PYTHONPATH=/root/e2e/RCU-w2/main-t090 python3 -m unittest -v qubesusbproxy.tests.TC_30_USBProxy_core3 -k test_090

======================================================================
FAIL: qubesusbproxy.tests/TC_30_USBProxy_core3/test_090_invalid_interfaces
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/e2e/RCU-w2/main-t090/qubesusbproxy/tests.py", line 1063, in test_090_invalid_interfaces
    self.assertEqual(dev.device_id, "1234:5678:s:u030101?******")
                     ^^^^^^^^^^^^^
  File "/root/e2e/RCU-w2/main-t090/qubesusbproxy/core3ext.py", line 406, in device_id
    interfaces = "".join(repr(ifc) for ifc in self.interfaces)
                                              ^^^^^^^^^^^^^^^
  File "/root/e2e/RCU-w2/main-t090/qubesusbproxy/core3ext.py", line 231, in interfaces
    result = self._load_interfaces_from_qubesdb()
  File "/root/e2e/RCU-w2/main-t090/qubesusbproxy/core3ext.py", line 256, in _load_interfaces_from_qubesdb
    DeviceInterface(
    ~~~~~~~~~~~~~~~^
        self._sanitize(ifc, safe_chars=string.hexdigits), devclass="usb"
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
  File "/usr/lib/python3.13/site-packages/qubes/device_protocol.py", line 724, in __init__
    raise ProtocolError("Invalid characters in interface encoding")
qubes.exc.ProtocolError: Invalid characters in interface encoding

----------------------------------------------------------------------
Ran 1 test in 0.080s

FAILED (failures=5)
[exit 1]

===== A2 PR66 fix on main, whole class (expect OK): tree=main-pr66 core-admin=installed
$ cd main-pr66 && PYTHONPATH=/root/e2e/RCU-w2/main-pr66 python3 -m unittest qubesusbproxy.tests.TC_30_USBProxy_core3
................
----------------------------------------------------------------------
Ran 16 tests in 0.723s

OK
[exit 0]

===== A3 PR66 head with the fix reverted (expect FAIL): tree=pr66-head-revertfix core-admin=installed
$ cd pr66-head-revertfix && PYTHONPATH=/root/e2e/RCU-w2/pr66-head-revertfix python3 -m unittest -v qubesusbproxy.tests.TC_30_USBProxy_core3 -k test_090

======================================================================
FAIL: qubesusbproxy.tests/TC_30_USBProxy_core3/test_090_invalid_interfaces
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/e2e/RCU-w2/pr66-head-revertfix/qubesusbproxy/tests.py", line 1063, in test_090_invalid_interfaces
    self.assertEqual(dev.device_id, "1234:5678:s:u030101?******")
                     ^^^^^^^^^^^^^
  File "/root/e2e/RCU-w2/pr66-head-revertfix/qubesusbproxy/core3ext.py", line 406, in device_id
    interfaces = "".join(repr(ifc) for ifc in self.interfaces)
                                              ^^^^^^^^^^^^^^^
  File "/root/e2e/RCU-w2/pr66-head-revertfix/qubesusbproxy/core3ext.py", line 231, in interfaces
    result = self._load_interfaces_from_qubesdb()
  File "/root/e2e/RCU-w2/pr66-head-revertfix/qubesusbproxy/core3ext.py", line 256, in _load_interfaces_from_qubesdb
    DeviceInterface(
    ~~~~~~~~~~~~~~~^
        self._sanitize(ifc, safe_chars=string.hexdigits), devclass="usb"
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
  File "/usr/lib/python3.13/site-packages/qubes/device_protocol.py", line 724, in __init__
    raise ProtocolError("Invalid characters in interface encoding")
qubes.exc.ProtocolError: Invalid characters in interface encoding

----------------------------------------------------------------------
Ran 1 test in 0.051s

FAILED (failures=5)
[exit 1]

===== A4 PR66 head as submitted, whole class (expect OK): tree=pr66-head core-admin=installed
$ cd pr66-head && PYTHONPATH=/root/e2e/RCU-w2/pr66-head python3 -m unittest qubesusbproxy.tests.TC_30_USBProxy_core3
................
----------------------------------------------------------------------
Ran 16 tests in 0.730s

OK
[exit 0]
```
Same four runs with core-admin main fb2b66d8 on PYTHONPATH:
```
Ran 16 tests in 0.702s
OK
[exit 0]
===== A1 PR66 new test on main (expect FAIL): tree=main-t090 core-admin=main
Ran 1 test in 0.049s
FAILED (failures=5)
[exit 1]
===== A2 PR66 fix on main, whole class (expect OK): tree=main-pr66 core-admin=main
Ran 16 tests in 0.647s
OK
[exit 0]
===== A3 PR66 head with the fix reverted (expect FAIL): tree=pr66-head-revertfix core-admin=main
Ran 1 test in 0.055s
FAILED (failures=5)
[exit 1]
===== A4 PR66 head as submitted, whole class (expect OK): tree=pr66-head core-admin=main
```
Trees: main-t090 = main 9d4e53d + the test only; main-pr66 = main 9d4e53d + test + fix (tree 5144ed37, the same tree as git merge-tree origin/main pr66, which is what CI tests); pr66-head-revertfix = PR head with the core3ext.py hunk reversed; pr66-head = 2fcea6e as submitted (tree 8de59312).

## CI's own check (mypy job of .gitlab-ci.yml in fedora:40, podman on the lane host)
```
mypy 1.15.0 (compiled: no)
===== mypy on main
Success: no issues found in 4 source files
[exit 0]
===== mypy on main-pr66
Success: no issues found in 4 source files
[exit 0]
===== mypy on pr66-head
Success: no issues found in 4 source files
[exit 0]
```

## Mechanical checks (qubes-description-quality style-check)
- `--kind shape --git <pr66 checkout> --base 4591e95`: tree 8de59312, 12 changed non-test code lines, 12 test code lines for 6 non-test lines, 0 failures, 0 warnings.
- `--kind commit-msg --repo QubesOS/qubes-app-linux-usb-proxy`: subject 56 characters (repository median 37, p90 60), 0 failures, 0 warnings.

## Same-expression counts in qubesusbproxy/core3ext.py (base 4591e95 -> head 2fcea6e)
- module-level `*_re = re.compile`: 3 -> 4 (a new value type next to usb_device_re, usb_connected_to_re, usb_device_hw_ident_re; no copy of an existing pattern)
- `DeviceInterface.unknown()`: 1 -> 2 (the existing default when the backend is down or the value is empty, plus the per-token fallback, both in _load_interfaces_from_qubesdb)
- `DeviceInterface(`: 1 -> 1; `self._sanitize(`: 8 -> 7; `string.hexdigits`: 1 -> 0; `untrusted_interfaces`: 3 -> 3

## State on GitHub
Snapshot 2026-12-15T13:08:50Z: open, mergeable=MERGEABLE, no reviews, no comments. `git merge-tree --write-tree origin/main pr66` is clean (tree 5144ed37). The revert 9d4e53d doesn't touch _load_interfaces_from_qubesdb(), which is identical on v4.3.6, v4.3.8, 4591e95 and 9d4e53d.

## End-to-end run (12 Dec, bare metal, from the PR body and test record)
Stock qubes-usb-proxy-dom0-4.3.6 against the same package rebuilt with this hunk; backend qube writing the QubesDB entries by hand. Stock: qvm-usb list fails and the qube with the assignment doesn't start ("Start failed: Invalid characters in interface encoding"). Patched: the device lists as "?******: Manuf Serial1" and the qube starts. Normal use (":030101:") lists "Keyboard: Manuf Serial1" and starts with both packages. Test record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md
