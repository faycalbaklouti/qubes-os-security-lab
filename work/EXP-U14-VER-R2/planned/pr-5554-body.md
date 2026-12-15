In Qube Settings, "Configure strict reset for PCI devices" never shows a device as selected, even when it has `no-strict-reset` set, and unselecting a device there changes nothing. So the option can be turned on in this window but not off again, and the window shows it as off while it is on. This is QubesOS/qubes-issues#5554, reported for R4.0 and closed unfixed when 4.0 reached end of life; it still happens with 4.3.25-1 on Qubes OS 4.3.2.

The window keeps the devices that have the option with `:` in the port id (`00:1f.3`) and compares them with port ids that use `_` (`00_1f.3`), so they never match. This keeps the port id as it is. Turning the option off now removes it instead of storing `False`, which qubesd up to 4.3.53 reads as on (QubesOS/qubes-issues#11357). A stored value is read with the values qubesd accepts as on, and the window remembers what it applied, so a second Apply in the same window works.

| Case | 4.3.25-1 | With this change | 4.3.25-1 again |
|---|---|---|---|
| The device has `no-strict-reset=True`. Open the dialog. | not selected | selected | not selected |
| Unselect it, OK, Apply. | still `no-strict-reset=True` | the option is removed | still `no-strict-reset=True` |
| No option yet. Select, Apply, unselect, Apply, in one window. | set, and still set | set, then removed | set, and still set |

The dialog for a device that has the option set, before and after:

![4.3.25-1: the device with no-strict-reset set is not selected](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__settings-pci-strict-reset-5554/shots/1-official-dialog.png)

![With this change: the device is selected](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__settings-pci-strict-reset-5554/shots/2-with-the-commit-dialog.png)

Tested on Qubes OS 4.3.2 in a nested lab with the official 4.3.25-1 package, a build of `v4.3.25-1` plus this commit made from the package's spec file, and the official package again. Adding a PCI device with "no strict reset", removing it, and saving another tab work the same in all three runs. The two new tests fail on `main` without the fix, pass with it, and fail again with the fix reverted; the settings tests go from 291 to 293 passed on `main` and from 280 to 282 on `release4.3`, where the commit cherry-picks cleanly. Logs, screenshots, scripts and package checks: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-manager__settings-pci-strict-reset-5554/README.md)

Not tested: starting a qube with the device (the lab has no IOMMU), `main` on a live system (it needs a newer core-admin-client than 4.3.2 has; the change to `settings.py` is the same patch on the tag), and pointer input: a script pressed the window's own buttons.

Fixes QubesOS/qubes-issues#5554

<details><summary>Official qubes-manager 4.3.25-1</summary>

```
## host: dom0 boot_id=c9003412-a75d-4e74-b4a9-3f31cef0422d 2026-12-14T06:25:28Z
qubes-manager-4.3.25-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch

=== strict-off: PCI device assigned with no-strict-reset=True; untick it in Qube Settings
$ qvm-device pci assign --required -o no-strict-reset=True e2e-u14-hvm dom0:00_1f.3
$ asg.py show    # before the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True
$ t02.py strict-off stock1    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  devices always connected: ['00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller']
  'Configure strict reset' button enabled=True
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  [full-screen screenshot] stock1-strict-off-strict-reset-dialog-1.png
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
  assignments after Apply (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
  driver finished
  (driver exit 0)
$ asg.py show    # after the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True

=== strict-on: PCI device assigned with strict reset; tick no-strict-reset, Apply, untick, Apply
$ qvm-device pci assign --required e2e-u14-hvm dom0:00_1f.3
$ asg.py show    # before the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=-
$ t02.py strict-on stock1    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  'Configure strict reset' button enabled=True
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  [full-screen screenshot] stock1-strict-on-strict-reset-dialog-1.png
  in the dialog: select; selected now ['00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller']; pressing OK
  pressing Apply
  assignments after the first Apply (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
  'Configure strict reset' button enabled=True
  strict-reset dialog (2) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', True)]
  [full-screen screenshot] stock1-strict-on-strict-reset-dialog-2.png
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
  assignments after the second Apply (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
  driver finished
  (driver exit 0)
$ asg.py show    # after the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True

=== devices-normal: add a PCI device and choose 'no strict reset' for it, Apply; then remove the device, Apply (normal use)
$ asg.py show    # before the GUI run
  (no assignments)
$ t02.py devices-normal stock1    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  devices always connected at start: []
  selecting available device '00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller'; pressing the add button
  'Configure strict reset' button enabled=True
  strict-reset dialog (new-device) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  [full-screen screenshot] stock1-devices-normal-strict-reset-dialog-new-device.png
  in the dialog: select; selected now ['00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller']; pressing OK
  pressing Apply
  assignments after adding the device with 'no strict reset' chosen (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:* mode=required options=no-strict-reset=True
  selecting the device in 'always connected'; pressing the remove button
  pressing Apply
  assignments after removing the device (fresh read from qubesd):
    (no pci assignments)
  driver finished
  (driver exit 0)
$ asg.py show    # after the GUI run
  (no assignments)

=== prohibit: tick 'Prohibit start' and press OK (normal use)
$ t02.py prohibit stock1    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  before (fresh read from qubesd): {'prohibit-start': None}
  'Prohibit start' ticked; rationale field shows 'Rationale for start prohibition...'
  pressing OK
  after OK (fresh read from qubesd): {'prohibit-start': 'Rationale for start prohibition...'}
  driver finished
  (driver exit 0)
```

</details>

<details><summary>4.3.25-1 plus this commit</summary>

```
## host: dom0 boot_id=c9003412-a75d-4e74-b4a9-3f31cef0422d 2026-12-14T06:34:35Z
qubes-manager-4.3.25-1.0.u14r2pr.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch

=== strict-off: PCI device assigned with no-strict-reset=True; untick it in Qube Settings
$ qvm-device pci assign --required -o no-strict-reset=True e2e-u14-hvm dom0:00_1f.3
$ asg.py show    # before the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True
$ t02.py strict-off pr    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=2a9006fe62beecbe
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  devices always connected: ['00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller']
  'Configure strict reset' button enabled=True
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', True)]
  [full-screen screenshot] pr-strict-off-strict-reset-dialog-1.png
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
  assignments after Apply (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=-
  driver finished
  (driver exit 0)
$ asg.py show    # after the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=-

=== strict-on: PCI device assigned with strict reset; tick no-strict-reset, Apply, untick, Apply
$ qvm-device pci assign --required e2e-u14-hvm dom0:00_1f.3
$ asg.py show    # before the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=-
$ t02.py strict-on pr    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=2a9006fe62beecbe
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  'Configure strict reset' button enabled=True
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  [full-screen screenshot] pr-strict-on-strict-reset-dialog-1.png
  in the dialog: select; selected now ['00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller']; pressing OK
  pressing Apply
  assignments after the first Apply (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
  'Configure strict reset' button enabled=True
  strict-reset dialog (2) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', True)]
  [full-screen screenshot] pr-strict-on-strict-reset-dialog-2.png
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
  assignments after the second Apply (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=-
  driver finished
  (driver exit 0)
$ asg.py show    # after the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=-

=== devices-normal: add a PCI device and choose 'no strict reset' for it, Apply; then remove the device, Apply (normal use)
$ asg.py show    # before the GUI run
  (no assignments)
$ t02.py devices-normal pr    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=2a9006fe62beecbe
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  devices always connected at start: []
  selecting available device '00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller'; pressing the add button
  'Configure strict reset' button enabled=True
  strict-reset dialog (new-device) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  [full-screen screenshot] pr-devices-normal-strict-reset-dialog-new-device.png
  in the dialog: select; selected now ['00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller']; pressing OK
  pressing Apply
  assignments after adding the device with 'no strict reset' chosen (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:* mode=required options=no-strict-reset=True
  selecting the device in 'always connected'; pressing the remove button
  pressing Apply
  assignments after removing the device (fresh read from qubesd):
    (no pci assignments)
  driver finished
  (driver exit 0)
$ asg.py show    # after the GUI run
  (no assignments)

=== prohibit: tick 'Prohibit start' and press OK (normal use)
$ t02.py prohibit pr    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=2a9006fe62beecbe
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  before (fresh read from qubesd): {'prohibit-start': None}
  'Prohibit start' ticked; rationale field shows 'Rationale for start prohibition...'
  pressing OK
  after OK (fresh read from qubesd): {'prohibit-start': 'Rationale for start prohibition...'}
  driver finished
  (driver exit 0)
```

</details>

<details><summary>Official 4.3.25-1 again</summary>

```
## host: dom0 boot_id=c9003412-a75d-4e74-b4a9-3f31cef0422d 2026-12-14T06:37:42Z
qubes-manager-4.3.25-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch

=== strict-off: PCI device assigned with no-strict-reset=True; untick it in Qube Settings
$ qvm-device pci assign --required -o no-strict-reset=True e2e-u14-hvm dom0:00_1f.3
$ asg.py show    # before the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True
$ t02.py strict-off stock2    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  devices always connected: ['00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller']
  'Configure strict reset' button enabled=True
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  [full-screen screenshot] stock2-strict-off-strict-reset-dialog-1.png
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
  assignments after Apply (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
  driver finished
  (driver exit 0)
$ asg.py show    # after the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True

=== strict-on: PCI device assigned with strict reset; tick no-strict-reset, Apply, untick, Apply
$ qvm-device pci assign --required e2e-u14-hvm dom0:00_1f.3
$ asg.py show    # before the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=-
$ t02.py strict-on stock2    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  'Configure strict reset' button enabled=True
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  [full-screen screenshot] stock2-strict-on-strict-reset-dialog-1.png
  in the dialog: select; selected now ['00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller']; pressing OK
  pressing Apply
  assignments after the first Apply (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
  'Configure strict reset' button enabled=True
  strict-reset dialog (2) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', True)]
  [full-screen screenshot] stock2-strict-on-strict-reset-dialog-2.png
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
  assignments after the second Apply (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
  driver finished
  (driver exit 0)
$ asg.py show    # after the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True

=== devices-normal: add a PCI device and choose 'no strict reset' for it, Apply; then remove the device, Apply (normal use)
$ asg.py show    # before the GUI run
  (no assignments)
$ t02.py devices-normal stock2    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  devices always connected at start: []
  selecting available device '00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller'; pressing the add button
  'Configure strict reset' button enabled=True
  strict-reset dialog (new-device) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  [full-screen screenshot] stock2-devices-normal-strict-reset-dialog-new-device.png
  in the dialog: select; selected now ['00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller']; pressing OK
  pressing Apply
  assignments after adding the device with 'no strict reset' chosen (fresh read from qubesd):
    e2e-u14-hvm pci dom0:00_1f.3:* mode=required options=no-strict-reset=True
  selecting the device in 'always connected'; pressing the remove button
  pressing Apply
  assignments after removing the device (fresh read from qubesd):
    (no pci assignments)
  driver finished
  (driver exit 0)
$ asg.py show    # after the GUI run
  (no assignments)

=== prohibit: tick 'Prohibit start' and press OK (normal use)
$ t02.py prohibit stock2    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/device_list.py sha256=7547c59c367ee034
  before (fresh read from qubesd): {'prohibit-start': None}
  'Prohibit start' ticked; rationale field shows 'Rationale for start prohibition...'
  pressing OK
  after OK (fresh read from qubesd): {'prohibit-start': 'Rationale for start prohibition...'}
  driver finished
  (driver exit 0)
```

</details>

<details><summary>Unit tests</summary>

```
## host: build-host boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636 2026-12-14T06:13:42Z
core-admin-client main 9bd168a0688eb48ff711a45994b393adcb1d9945 Mon Dec 7 20:40:39 2026 +0100
core-admin-client release4.3 57a4b6c6baff05217abf071452da141e5a800f33 Mon Nov 16 05:55:28 2026 +0100
linux-utils 3272160ced6ab83cdb43549c19b9e0c049f52e13 Wed Dec 9 08:48:39 2026 +0100
core-qrexec af105736920a03d5ad1baa4c0406c67578404d20 Mon Dec 7 12:07:41 2026 +0100
=== qubes-manager: the PR's new tests on testonly
## qubes-manager testonly 19bdd9b TEST ONLY (not for upstream): the PR's tests without the fix; qubesadmin from core-admin-client 9bd168a
    @check_errors
    @check_errors
FAILED qubesmanager/tests/test_vm_settings.py::test_605_device_no_strict_reset[test-pci-dev]
FAILED qubesmanager/tests/test_vm_settings.py::test_606_device_no_strict_reset_false[test-pci-dev]
2 failed, 291 deselected, 9 warnings in 0.61s
UNIT_EXIT 1
=== qubes-manager: the PR's new tests on pr
## qubes-manager pr b6776a1 settings: show and clear the no-strict-reset option of PCI devices; qubesadmin from core-admin-client 9bd168a
2 passed, 291 deselected, 9 warnings in 0.54s
UNIT_EXIT 0
=== qubes-manager: the PR's new tests on pr-reverted
## qubes-manager pr-reverted 5196139 TEST ONLY (not for upstream): the PR with its fix reverted, tests kept; qubesadmin from core-admin-client 9bd168a
    @check_errors
    @check_errors
FAILED qubesmanager/tests/test_vm_settings.py::test_605_device_no_strict_reset[test-pci-dev]
FAILED qubesmanager/tests/test_vm_settings.py::test_606_device_no_strict_reset_false[test-pci-dev]
2 failed, 291 deselected, 9 warnings in 0.62s
UNIT_EXIT 1
=== qubes-manager: full suite qubesmanager/tests/test_vm_settings.py on main
## qubes-manager main 55a87fe Merge remote-tracking branch 'origin/pr/477'; qubesadmin from core-admin-client 9bd168a
291 passed, 9 warnings in 15.62s
UNIT_EXIT 0
=== qubes-manager: full suite qubesmanager/tests/test_vm_settings.py on pr
## qubes-manager pr b6776a1 settings: show and clear the no-strict-reset option of PCI devices; qubesadmin from core-admin-client 9bd168a
293 passed, 9 warnings in 16.06s
UNIT_EXIT 0

## host: build-host 2026-12-14T06:39:18Z; qubesadmin from core-admin-client release4.3
=== qubes-manager: new tests on release4.3 + commit
## qubes-manager pr-r43 377bc50 settings: show and clear the no-strict-reset option of PCI devices; qubesadmin from core-admin-client 57a4b6c
2 passed, 280 deselected in 0.51s
UNIT_EXIT 0
=== qubes-manager: test_vm_settings.py on release4.3
## qubes-manager release4.3 15f8d8e version 4.3.25-1; qubesadmin from core-admin-client 57a4b6c
280 passed, 2 warnings in 14.50s
UNIT_EXIT 0
=== qubes-manager: test_vm_settings.py on release4.3 + commit
## qubes-manager pr-r43 377bc50 settings: show and clear the no-strict-reset option of PCI devices; qubesadmin from core-admin-client 57a4b6c
282 passed, 2 warnings in 14.25s
UNIT_EXIT 0
```

</details>

Written with AI assistance.
