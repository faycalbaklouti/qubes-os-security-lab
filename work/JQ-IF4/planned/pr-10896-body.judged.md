In Global Config, Device Assignments shows every rule whose device is unplugged with the same label, `(sys-usb) ?******: unknown vendor unknown usb device`. With two such rules for one qube, adding or editing any rule raises a false "Duplicate rules" error.

The duplicate check compared the rendered labels, so two different devices with the same label counted as the same rule. Rules are now compared by backend, device class, port and device ID, and rules for missing devices show their saved device ID so they can be told apart. When several plugged devices match one rule (qubesadmin raises `ProtocolError` there), the row was blank, and it now shows the device ID too.

Two small fixes sit in the same code path. The Edit dialog now shows its "This device is not currently connected" notice for a missing device. It used to check `is_device_id_set`, which is also true for the `UnknownDevice` that qubesadmin returns for a missing device. Row labels now escape Pango markup, since they include device data.

| Two unplugged USB rules for `work` (`1209:0001:SN1001:u030101`, `1209:0002:SN1002:u030101`), a third device plugged in | 4.3.26 | With this change |
|---|---|---|
| Labels of the two unplugged rules | both `(sys-usb) ?******: unknown vendor unknown usb device` | `(sys-usb) 1209:0001:SN1001:u030101 (?******: ...)` and `(sys-usb) 1209:0002:SN1002:u030101 (?******: ...)` |
| Add a rule for the third device to `work` | "Duplicate rules" error, both unplugged rows marked as errors | no error, all three rules saved |
| Edit an unplugged rule | no notice, device list enabled (unit test on `main`) | notice shown, device list disabled |

A rule that really duplicates another one still raises the error, checked live and in the new unit test.

Before, adding the third rule:

![Before: Duplicate rules error and two identical rows for unplugged devices](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/53a848b305ba2ba2265462cc5f2451696ab98708/proofs/QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896/before-duplicate-rules-error.png)

After, same steps:

![After: the unplugged rules show their device IDs and the third rule is added without an error](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/53a848b305ba2ba2265462cc5f2451696ab98708/proofs/QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896/after-three-rules-saved.png)

Key lines from the dom0 runs:

```text
# qubes-desktop-linux-manager-4.3.26-1.fc41 (stock)
AFTER_ADD_ROWS (3), error_rows=2, modal_dialogs=1:
  row[0]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[1]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
  MODAL_DIALOG title='Duplicate rules'

# qubes-desktop-linux-manager-4.3.26-1.1.fc41 (with this change)
AFTER_ADD_ROWS (3), error_rows=0, modal_dialogs=0:
  row[0]: text='(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[1]: text='(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
SAVED_TO_QUBESD=OK
```

Tested on Qubes OS 4.3.2 (Xen 4.19.6, `qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36`), installed in a nested VM with KSM on in the outer host. The commit was applied to 4.3.26 and installed in dom0 as an RPM, because `main` needs a newer `python3-qubesadmin` than 4.3.2 has. It cherry-picks cleanly onto `release4.3`. A script drove Global Config on dom0's display and read the rows back, and the screenshots are full captures of that display. The devices were `dummy_hcd` USB gadgets in `sys-usb`, not real drives. The two new unit tests fail on `main` without the fix and pass with it, and `black` 26.5.1, `pylint` (10.00/10) and `mypy` are clean.

Raw logs and screenshots: [proof record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/53a848b305ba2ba2265462cc5f2451696ab98708/proofs/QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896/README.md)

<details><summary>Before: stock 4.3.26 in dom0 (the script ran the GUI steps twice with identical output; one copy shown)</summary>

```text
=== HOST / DOM0 IDENTITY & VERSIONS ===
2026-12-13T00:35:37Z
45920d8d-511d-479c-9b85-4eda3c136e40
dom0
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
=== CURRENT EXPOSED USB DEVICES (g0 & g1 unplugged, g2 & g3 plugged in) ===
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  
=== CURRENT SAVED ASSIGNMENTS ON work ===
  'sys-usb:*:1209:0001:SN1001:u030101' port_id= * device_id= 1209:0001:SN1001:u030101 mode= AssignmentMode.AUTO
  'sys-usb:*:1209:0002:SN1002:u030101' port_id= * device_id= 1209:0002:SN1002:u030101 mode= AssignmentMode.AUTO

INITIAL_ROWS (2):
  row[0]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=False
  row[1]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=False
SELECTING_THIRD_DEVICE_ID='1209:0003:SN1003:u030101'
AFTER_ADD_ROWS (3), error_rows=2, modal_dialogs=1:
  row[0]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[1]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
  MODAL_DIALOG title='Duplicate rules'
=== ASSIGNMENTS AFTER GUI ===
[('*', '1209:0001:SN1001:u030101', 'AssignmentMode.AUTO'), ('*', '1209:0002:SN1002:u030101', 'AssignmentMode.AUTO')]
```
</details>

<details><summary>After: 4.3.26 with this change in dom0 (one of two identical copies shown)</summary>

```text
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-desktop-linux-manager-4.3.26-1.1########################################
Cleaning up / removing...
qubes-desktop-linux-manager-4.3.26-1.f########################################
qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch

=== HOST / DOM0 IDENTITY & VERSIONS ===
2026-12-13T00:35:59Z
45920d8d-511d-479c-9b85-4eda3c136e40
dom0
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
=== CURRENT EXPOSED USB DEVICES (g0 & g1 unplugged, g2 & g3 plugged in) ===
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  
=== CURRENT SAVED ASSIGNMENTS ON work ===
  'sys-usb:*:1209:0001:SN1001:u030101' port_id= * device_id= 1209:0001:SN1001:u030101 mode= AssignmentMode.AUTO
  'sys-usb:*:1209:0002:SN1002:u030101' port_id= * device_id= 1209:0002:SN1002:u030101 mode= AssignmentMode.AUTO

INITIAL_ROWS (2):
  row[0]: text='(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[1]: text='(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
SELECTING_THIRD_DEVICE_ID='1209:0003:SN1003:u030101'
AFTER_ADD_ROWS (3), error_rows=0, modal_dialogs=0:
  row[0]: text='(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[1]: text='(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
SAVED_TO_QUBESD=OK
=== ASSIGNMENTS AFTER GUI ===
[('*', '1209:0001:SN1001:u030101', 'AssignmentMode.AUTO'), ('*', '1209:0002:SN1002:u030101', 'AssignmentMode.AUTO'), ('*', '1209:0003:SN1003:u030101', 'AssignmentMode.AUTO')]
```
</details>

<details><summary>Regression check: Edit on an unplugged rule, a real duplicate, qui-devices</summary>

```text
=== LIVE REGRESSION CHECK (#10896) ===
2026-12-13T00:37:37Z
45920d8d-511d-479c-9b85-4eda3c136e40
dom0
qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch
LOADED_SAVED_ROWS: 3
  saved_row[0]: '(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) '
  saved_row[1]: '(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) '
  saved_row[2]: '(sys-usb) Keyboard: Generic pid.codes Test PID '
EDIT_UNPLUGGED_UNKNOWN_BOX_VISIBLE: True COMBO_SENSITIVE: False
TRUE_DUPLICATE_SHOW_ERROR_CALLED: True Duplicate rules
Warning: The unit file, source configuration file or drop-ins of qubes-widget@qui-devices.service changed on disk. Run 'systemctl --user daemon-reload' to reload units.
active
CLEANED_WORK_ASSIGNMENTS=OK
```
</details>

<details><summary>Unit tests on main: new tests fail without the fix, pass with it; black, pylint, mypy</summary>

```text
# fedora:41 container, PYTHONPATH with qubes-core-admin-client and qubes-core-qrexec as in .gitlab-ci.yml
# A: the two new tests without the fix
git apply --include='qubes_config/tests/*' fix.patch
xvfb-run -a python3 -m pytest -q qubes_config/tests/test_device_attachments.py -k "missing_device_rules_no_false_duplicate or ambiguous_device_protocol_error_fallback"
# B: throwaway check (not part of this PR): open Edit on an unplugged port="*" rule, without the fix
# C: the whole test file and the same throwaway check with the fix
git apply fix.patch
xvfb-run -a python3 -m pytest -q qubes_config/tests/test_device_attachments.py
# D: black --check qubes_config/global_config/device_attachments.py qubes_config/tests/test_device_attachments.py

=== START 2026-12-13T01:19:29Z
=== dlm main: 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2 Merge remote-tracking branch 'origin/pr/367'
=== core-admin-client: 9bd168a0688eb48ff711a45994b393adcb1d9945
=== A: main + the two new tests only (expected: both fail)
 qubes_config/tests/test_device_attachments.py | 106 ++++++++++++++++++++++++++
 1 file changed, 106 insertions(+)
>           assert any("0781:5581:AA11:u080650" in text for text in labels)
E           assert False
qubes_config/tests/test_device_attachments.py:1378: AssertionError
        assert target_row is not None
>       assert "1:2:u011010" in target_row.dev_label.get_text()
E       AssertionError: assert '1:2:u011010' in '(sys-usb)  '
qubes_config/tests/test_device_attachments.py:1455: AssertionError
FAILED qubes_config/tests/test_device_attachments.py::test_missing_device_rules_no_false_duplicate
FAILED qubes_config/tests/test_device_attachments.py::test_ambiguous_device_protocol_error_fallback
2 failed, 35 deselected, 1 warning in 0.45s
=== B: main + scratch Edit-dialog check (expected: fails on main)
SCRATCH_LABEL '(sys-usb) ?******: unknown vendor unknown usb device '
SCRATCH_EDIT unknown_box_visible=False dev_combo_sensitive=True
            assert len(rows) == 1
            print("SCRATCH_LABEL", repr(rows[0].dev_label.get_text()))
            print("SCRATCH_EDIT unknown_box_visible=%s dev_combo_sensitive=%s" % (visible, sensitive))
>           assert visible
E           assert False
FAILED qubes_config/tests/test_zz_scratch_edit.py::test_scratch_edit_unplugged_rule_shows_unknown_box
1 failed, 2 warnings in 0.26s
=== C: main + full patch (expected: all pass)
 qubes_config/global_config/device_attachments.py |  53 +++++++++---
 qubes_config/tests/test_device_attachments.py    | 106 +++++++++++++++++++++++
 2 files changed, 147 insertions(+), 12 deletions(-)

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
37 passed, 37 warnings in 6.35s
SCRATCH_LABEL '(sys-usb) 0781:5581:AA11:u080650 (?******: unknown vendor unknown usb device) '
SCRATCH_EDIT unknown_box_visible=True dev_combo_sensitive=False
1 passed, 2 warnings in 0.21s
=== D: black --check on the committed files
python -m black, 26.5.1 (compiled: yes)
All done! ✨ 🍰 ✨
2 files would be left unchanged.
=== DONE 2026-12-13T01:20:10Z

# pylint and mypy on the changed files (from the proof record's ci-unit-lint.log)
Your code has been rated at 10.00/10
Success: no issues found in 1 source file
```
</details>

Fixes QubesOS/qubes-issues#10896

Written with AI assistance.
