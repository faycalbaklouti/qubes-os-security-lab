# U2F / USB-proxy security hardening - verification evidence

> **Second review pass (30 November 2026):** `qubes-app-u2f.patch` and `qubes-app-linux-usb-proxy.patch` are unchanged in the second pass and were not re-tested in it; they still apply with `git am` ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)).

Source report: `/srv/qubes-lab/reports/phase2/usb-u2f.md` (findings F1-F6; F7 was out of scope for this task and is not addressed).
Host: <redacted-ip>. Branch in both repos: `fix/security-hardening`, author `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`.

## Commits and patches

| Repo | Base | Commit on fix/security-hardening | Patch |
|------|------|-----------------------------------|-------|
| qubes-app-u2f | c3e581b | 6199b24591c5c7f018efa762de243df8fa0365b4 | /srv/qubes-lab/patches/qubes-app-u2f.patch |
| qubes-app-linux-usb-proxy | e15ab90 | 01acd24825194f5b4452a2e12ad69b26853fbb9d | /srv/qubes-lab/patches/qubes-app-linux-usb-proxy.patch |

Each patch is `git diff HEAD~1`, and `git apply --check -R` passes against the committed tree.

## Fixes

- **F1** `hidemu.py handle_hid_output`: drop reports with size outside `HID_FRAME_SIZE..UHID_DATA_MAX`, with a warning log. Copy the frame through `CTAPHIDPacket.from_buffer_copy(bytes(data)[size-64:size])` instead of `from_address(addressof(data) + size - 64)`.
- **F2** `protocol.py RequestWrapper.from_bytes`: the `elif` becomes `if`, so `ctap2-disable` also applies when `ctap1-disable` exists.
- **F3** `hidemu.py`:
  - `CTAPHIDChannel.init` raises `INVALID_LENGTH` when `bcnt > MAX_MSG_SIZE`.
  - `bcnt == 0` completes immediately.
  - `cont()` calls `self.sync()` on any `CtapError`, so a bad sequence no longer wedges the channel.
  - `create_new_channel` caps allocated channels at `MAX_CHANNELS = 128` and evicts the oldest (never the broadcast channel).
- **F4**:
  - An empty request returns `InvalidRequest(WRONG_DATA)`.
  - An APDU response shorter than 2 bytes returns `ApduError(WRONG_DATA)`.
  - `PrintableApduError.__str__` decodes with `errors='replace'`.
- **F5** `core3ext.py`: the serial goes into `self._serial` instead of overwriting `self._name`.
- **F6** `qubes.USBDetach` and `usb-import` (`wait_for_attached`, `wait_for_detached`):
  - `if ! x=$(grep ...); then status=$?` (always 0) becomes `x=$(grep ...) || { status=$?; ... }`.
  - `[[ ]]` becomes `[ ]`.
  - USBDetach now exits 1 when the port is missing and 2 on a grep error.

## Regression tests added

- qubes-app-u2f `qubesctap/tests/test_hidemu.py`:
  - `test_handle_hid_output_rejects_bad_report_size[0,1,63,4097]` (F1)
  - `test_handle_hid_output_accepts_valid_report_size[64,65]` (F1 controls)
  - `test_zero_length_message_completes_and_channel_reusable`, `test_oversize_bcnt_rejected_and_channel_reusable`, `test_invalid_seq_resets_channel`, `test_channel_table_is_bounded` (F3)

  The F1 test places the event's `data` array 64 bytes into a larger buffer the test owns, so the pre-fix out-of-bounds read is deterministic. Scheduled coroutines are collected and awaited explicitly, with no sleeps.
- qubes-app-u2f `qubesctap/tests/test_protocol.py`:
  - `test_from_bytes_honours_disable_files` over all 4 combinations (F2)
  - `test_request_wrapper_rejects_empty_request`, `test_apdu_response_wrapper_malformed[b'', b'\x90', b'\xff\x6f\x00']`, `test_printable_apdu_error_non_utf8_data` (F4)
- qubes-app-linux-usb-proxy `qubesusbproxy/tests.py`:
  - `TC_30...test_100_device_name_and_serial_cached` (F5)
  - New `TC_40_USBProxy_scripts` (F6, registered in `list_unit_tests`). It runs the real script code under `dash` against a temporary fake sysfs tree: USBDetach with `/sys/` and `/var/run/` rebased into a tmpdir, and the `wait_for_*` functions extracted from usb-import.

## Test environment

- Python test deps installed into `/srv/qubes-lab/.venv` only: `fido2==1.2.0`, `pytest-asyncio`, `lxml`, `jinja2`, `docutils`, `pyyaml`, `setuptools` (provides `distutils` for qubes.tests).
- The system `python3-libvirt` 10.0.0 bindings are exposed to the venv through symlinks in `/srv/qubes-lab/.venv/libvirt-shim` plus a `system-libvirt.pth`. A pip build of `libvirt-python` was not possible because the libvirt dev headers are missing.
- usb-proxy tests run with `PYTHONPATH=.:../qubes-core-admin:../qubes-core-qrexec`. u2f tests run with `PYTHONPATH=.`.
- No C sources exist in either repo, so no gcc/ASan build applies.

## Pre-fix failures (new tests on unpatched HEAD)

### qubes-app-u2f @ c3e581b (14 failed, 5 controls passed)
```
c3e581b
FFFF..FFFF...FFFFFF                                                      [100%]
=================================== FAILURES ===================================
E   AssertionError: Expected mock to not have been awaited. Awaited 1 times.
/usr/lib/python3.12/unittest/mock.py:2400: AssertionError: Expected mock to not have been awaited. Awaited 1 times.
E   AssertionError: Expected mock to not have been awaited. Awaited 1 times.
/usr/lib/python3.12/unittest/mock.py:2400: AssertionError: Expected mock to not have been awaited. Awaited 1 times.
E   AssertionError: Expected mock to not have been awaited. Awaited 1 times.
/usr/lib/python3.12/unittest/mock.py:2400: AssertionError: Expected mock to not have been awaited. Awaited 1 times.
E   AssertionError: Expected mock to not have been awaited. Awaited 1 times.
/usr/lib/python3.12/unittest/mock.py:2400: AssertionError: Expected mock to not have been awaited. Awaited 1 times.
E   AssertionError: assert [call(4294967...63>, b'\x06')] == [call(4294967...ING: 1>, b'')]
      
      At index 0 diff: call(4294967295, <CTAPHID.ERROR: 63>, b'\x04') != call(4294967295, <CTAPHID.PING: 1>, b'')
      Use -v to get more diff
/srv/qubes-lab/repos/qubes-app-u2f/qubesctap/tests/test_hidemu.py:291: AssertionError: assert [call(4294967...63>, b'\x06')] == [call(4294967...ING: 1>, b'')]
E   AssertionError: assert [call(4294967...63>, b'\x06')] == [call(4294967...NG: 1>, b'A')]
      
      At index 0 diff: call(4294967295, <CTAPHID.ERROR: 63>, b'\x06') != call(4294967295, <CTAPHID.ERROR: 63>, b'\x03')
      Right contains one more item: call(4294967295, <CTAPHID.PING: 1>, b'A')
      Use -v to get more diff
/srv/qubes-lab/repos/qubes-app-u2f/qubesctap/tests/test_hidemu.py:306: AssertionError: assert [call(4294967...63>, b'\x06')] == [call(4294967...NG: 1>, b'A')]
E   AssertionError: assert [call(4294967...63>, b'\x06')] == [call(4294967...NG: 1>, b'A')]
      
      At index 1 diff: call(4294967295, <CTAPHID.ERROR: 63>, b'\x06') != call(4294967295, <CTAPHID.PING: 1>, b'A')
      Use -v to get more diff
/srv/qubes-lab/repos/qubes-app-u2f/qubesctap/tests/test_hidemu.py:322: AssertionError: assert [call(4294967...63>, b'\x06')] == [call(4294967...NG: 1>, b'A')]
E   AttributeError: module 'qubesctap.client.hidemu' has no attribute 'MAX_CHANNELS'
/srv/qubes-lab/repos/qubes-app-u2f/qubesctap/tests/test_hidemu.py:334: AttributeError: module 'qubesctap.client.hidemu' has no attribute 'MAX_CHANNELS'
E   assert False == True
     +  where False = isinstance(GetInfo(), InvalidRequest)
     +    where GetInfo() = <qubesctap.protocol.CborRequestWrapper object at 0x799bc9ce71d0>.data
------------------------------ Captured log call -------------------------------
WARNING  ctap.request:protocol.py:158 CTAP1 protocol is disabled. To enable this protocol remove following files: /tmp/pytest-of-ubuntu/pytest-2/test_from_bytes_honours_disabl3/ctap1-disable
ERROR    ctap.request:protocol.py:187 Parsing error: Unknown request type code: 0 with cbor data: b'\x01\x03\x00\x00\x00@\xe0>\xe5l\xb6\xd6}\x83L{\x82m\x10_\xc2\xbb\x7fL\xaf\x9c\xbcx:/\xd9g\xae\xa4\xea\x8bws\xc4l\xef\x82\xad\x1bTdwY\x1d\x00\x8b\x08u\x9e\xc3\xe6\xd2\xec\xb4\xf3\x94t\xbf\xeaii\x92]\x03\xb7\x00\x00'
WARNING  ctap.request:protocol.py:190 return InvalidRequest(WRONG_DATA)
WARNING  ctap.request:protocol.py:158 CTAP1 protocol is disabled. To enable this protocol remove following files: /tmp/pytest-of-ubuntu/pytest-2/test_from_bytes_honours_disabl3/ctap1-disable
/srv/qubes-lab/repos/qubes-app-u2f/qubesctap/tests/test_protocol.py:157: assert False == True
E   IndexError: index out of range
/srv/qubes-lab/repos/qubes-app-u2f/qubesctap/protocol.py:168: IndexError: index out of range
E   struct.error: unpack requires a buffer of 2 bytes
/srv/qubes-lab/repos/qubes-app-u2f/qubesctap/protocol.py:302: struct.error: unpack requires a buffer of 2 bytes
E   struct.error: unpack requires a buffer of 2 bytes
/srv/qubes-lab/repos/qubes-app-u2f/qubesctap/protocol.py:302: struct.error: unpack requires a buffer of 2 bytes
E   ValueError: 28416 is not a valid APDU
During handling of the above exception, another exception occurred:
E   UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte
/srv/qubes-lab/repos/qubes-app-u2f/qubesctap/ctap1.py:55: UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte
E   ValueError: 28416 is not a valid APDU
During handling of the above exception, another exception occurred:
E   UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte
/srv/qubes-lab/repos/qubes-app-u2f/qubesctap/ctap1.py:55: UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte
=========================== short test summary info ============================
FAILED qubesctap/tests/test_hidemu.py::test_handle_hid_output_rejects_bad_report_size[0]
FAILED qubesctap/tests/test_hidemu.py::test_handle_hid_output_rejects_bad_report_size[1]
FAILED qubesctap/tests/test_hidemu.py::test_handle_hid_output_rejects_bad_report_size[63]
FAILED qubesctap/tests/test_hidemu.py::test_handle_hid_output_rejects_bad_report_size[4097]
FAILED qubesctap/tests/test_hidemu.py::test_zero_length_message_completes_and_channel_reusable
FAILED qubesctap/tests/test_hidemu.py::test_oversize_bcnt_rejected_and_channel_reusable
FAILED qubesctap/tests/test_hidemu.py::test_invalid_seq_resets_channel - Asse...
FAILED qubesctap/tests/test_hidemu.py::test_channel_table_is_bounded - Attrib...
FAILED qubesctap/tests/test_protocol.py::test_from_bytes_honours_disable_files[True-True]
FAILED qubesctap/tests/test_protocol.py::test_request_wrapper_rejects_empty_request
FAILED qubesctap/tests/test_protocol.py::test_apdu_response_wrapper_malformed[]
FAILED qubesctap/tests/test_protocol.py::test_apdu_response_wrapper_malformed[\x90]
FAILED qubesctap/tests/test_protocol.py::test_apdu_response_wrapper_malformed[\xffo\x00]
FAILED qubesctap/tests/test_protocol.py::test_printable_apdu_error_non_utf8_data
14 failed, 5 passed, 73 deselected in 0.07s
```

### qubes-app-linux-usb-proxy @ e15ab90 (5 failed, 1 control passed)
```
e15ab90
FFF.FF                                                                   [100%]
=================================== FAILURES ===================================
E   AssertionError: 'SER01' != 'Widget'
    - SER01
    + Widget
/usr/lib/python3.12/unittest/case.py:715: AssertionError: 'SER01' != 'Widget'
E   AssertionError: 0 != 1 : Failed to find USB port '0002'
/usr/lib/python3.12/unittest/case.py:878: AssertionError: 0 != 1 : Failed to find USB port '0002'
E   AssertionError: 0 != 2 : grep: /tmp/tmpjwur6yeh/sys/devices/platform/vhci_hcd/status: Is a directory
    Failed to find USB port '0002'
/usr/lib/python3.12/unittest/case.py:878: AssertionError: 0 != 2 : grep: /tmp/tmpjwur6yeh/sys/devices/platform/vhci_hcd/status: Is a directory
E   AssertionError: 0 != 2 : grep: /tmp/tmppwskgda_/sys/devices/platform/vhci_hcd/status: Is a directory
    dash: 9: [[: not found
/usr/lib/python3.12/unittest/case.py:878: AssertionError: 0 != 2 : grep: /tmp/tmppwskgda_/sys/devices/platform/vhci_hcd/status: Is a directory
E   AssertionError: 0 != 2 : grep: /tmp/tmpgc6ndatg/sys/devices/platform/vhci_hcd/status: Is a directory
    dash: 21: [[: not found
/usr/lib/python3.12/unittest/case.py:878: AssertionError: 0 != 2 : grep: /tmp/tmpgc6ndatg/sys/devices/platform/vhci_hcd/status: Is a directory
=========================== short test summary info ============================
FAILED qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_100_device_name_and_serial_cached
FAILED qubesusbproxy/tests.py::TC_40_USBProxy_scripts::test_000_usb_detach_port_not_found
FAILED qubesusbproxy/tests.py::TC_40_USBProxy_scripts::test_001_usb_detach_status_unreadable
FAILED qubesusbproxy/tests.py::TC_40_USBProxy_scripts::test_011_usb_import_wait_for_detached_status_error
FAILED qubesusbproxy/tests.py::TC_40_USBProxy_scripts::test_012_usb_import_wait_for_attached_status_error
5 failed, 1 passed, 29 deselected in 0.46s
```

## Post-fix results (committed trees)

### qubes-app-u2f @ 6199b24
```
$ pytest -q <new regression tests>
19 passed, 73 deselected
$ pytest -q qubesctap/tests          # full suite (baseline before change: 73 passed)
92 passed in 1.15s
```

### qubes-app-linux-usb-proxy @ 01acd24
```
01acd24
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_010_on_qdb_change_multiple_assignments_including_full PASSED [  5%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_011_on_qdb_change_multiple_assignments_port_vs_dev PASSED [ 11%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_012_on_qdb_change_multiple_assignments_dev PASSED [ 16%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_013_on_qdb_change_two_fronts PASSED [ 22%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_014_failed_confirmation PASSED [ 27%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_015_successful_confirmation PASSED [ 33%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_016_on_qdb_change_ask PASSED [ 38%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_020_on_startup_multiple_assignments_including_full PASSED [ 44%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_021_on_startup_multiple_assignments_port_vs_dev PASSED [ 50%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_022_on_startup_multiple_assignments_dev PASSED [ 55%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_023_on_startup_already_attached PASSED [ 61%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_030_on_domain_shutdown_frontend PASSED [ 66%]
qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_100_device_name_and_serial_cached PASSED [ 72%]
qubesusbproxy/tests.py::TC_40_USBProxy_scripts::test_000_usb_detach_port_not_found PASSED [ 77%]
qubesusbproxy/tests.py::TC_40_USBProxy_scripts::test_001_usb_detach_status_unreadable PASSED [ 83%]
qubesusbproxy/tests.py::TC_40_USBProxy_scripts::test_010_usb_import_wait_for_detached_port_gone PASSED [ 88%]
qubesusbproxy/tests.py::TC_40_USBProxy_scripts::test_011_usb_import_wait_for_detached_status_error PASSED [ 94%]
qubesusbproxy/tests.py::TC_40_USBProxy_scripts::test_012_usb_import_wait_for_attached_status_error PASSED [100%]
====================== 18 passed, 17 deselected in 1.05s =======================
3 failed, 18 passed, 14 skipped in 1.08s
sh -n / dash -n OK: qubes-rpc/qubes.USBDetach
sh -n / dash -n OK: src/usb-import
```

The full `tests.py` run reports `3 failed, 18 passed, 14 skipped`. All 18 runnable unit tests pass (TC_30 12 existing + 1 new, TC_40 5 new). The other results are the same before and after the change and are unrelated to it:
- The 3 failures are `TC_00_USBProxy`. These are live-VM `qubes.tests.extra.ExtraTestCase` tests that need a Qubes dom0 template; with `template` unset they fail in `setUp` with `TypeError: argument of type 'NoneType' is not iterable`, identically on the unpatched baseline.
- The 14 skips are `TC_20_USBProxy_core3`, skipped as "outside dom0".

## Static checks

- `sh -n` and `dash -n` pass on `qubes-rpc/qubes.USBDetach` and `src/usb-import`. No `[[` remains in either file.
- `git diff --check` is clean in both repos.
- `mypy` on the changed u2f modules reports no issues.
- pyflakes is clean on the changed usb-proxy files. The single pyflakes note on u2f (`hidemu.py:34 'fido2.ctap1.APDU' imported but unused`, already `pylint: disable`d) predates this change.
