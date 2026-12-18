# Global Config: rules for unplugged USB devices looked the same and raised a false "Duplicate rules" error

Two Device Assignment rules in Global Config showed the same label when their USB devices were unplugged. Adding a rule for a third device then raised a false **Duplicate rules** error. With the patch, each such rule shows its saved device id, the third rule saves, and a real duplicate is still refused. Both rules match by device identity only (`port_id="*"`). This is [QubesOS/qubes-issues#10896](https://github.com/QubesOS/qubes-issues/issues/10896), which a user reported. The patched dom0 package ran on Qubes OS 4.3.2, and the raw logs are listed under [Files](#files).

The issue was open on 18 December 2026. No pull request was opened for the fix. New pull requests for bugs without a security impact were paused on 14 December 2026, so the patch stays in this tracker.

The patch is [`0001-global_config-distinguish-missing-device-assignment-.patch`](0001-global_config-distinguish-missing-device-assignment-.patch), commit `4218b29d7c80` on `QubesOS/qubes-desktop-linux-manager` `main` `364dc8a94d3d`. The live dom0 RPM was tested as a clean cherry-pick `6e97cdca6fa4` onto `v4.3.26` (tag object `04b471e4e88b`, commit `04cf4265`), because `main` requires `python3-qubesadmin >= 4.4.3`.

## Result

Two USB rules by device identity only (`port="*"`), for `1209:0001:SN1001:u030101` and `1209:0002:SN1002:u030101`, assign those devices to `work`, and both devices are unplugged. A 3rd USB device, `1209:0003:SN1003:u030101`, is plugged in.

| Scenario | Stock | Patched |
|---|---|---|
| Labels of the two unplugged rules | identical | each shows its device id |
| Adding the third rule | 2 rows marked as errors, **Duplicate rules** dialog | no error, no dialog, all 3 saved |
| Opening Edit on an unplugged rule | from the code, not logged: the note that the device is not connected stays hidden, and the empty device list stays active | the note is shown, and the device list is inactive |
| Adding a real duplicate rule | flagged as **Duplicate rules** | still flagged |

Stock is `4.3.26-1.fc41` and patched `4.3.26-1.1.fc41`.

- Labels: on stock, both unplugged rules render as `(sys-usb) ?******: unknown vendor unknown usb device`. With the patch, each label prepends its saved `device_id`: `(sys-usb) 1209:0001:SN1001:u030101 (?******...)` and `(sys-usb) 1209:0002:SN1002:u030101 (?******...)`.
- The third device-identity rule is `1209:0003:SN1003:u030101` -> `work`. Stock reports `error_rows=2`, and the modal **`Duplicate rules`** error dialog pops up. With the patch, the log reports `error_rows=0` and `modal_dialogs=0`, and `qubesd` saves all 3 assignments.
- Edit on an unplugged `port="*"` rule: the dialog's `unknown_box` marks a device that isn't connected. On stock it stays hidden, because `is_device_id_set` is `True` on `UnknownDevice` with explicit `device_id`, and the empty combo is left sensitive. With the patch `unknown_box` is visible (`True`) and the device combo insensitive (`False`) (`regression.log`).
- The real duplicate is `1209:0003:SN1003:u030101`, `port="*"` -> `work` twice. The patch still flags it as `Duplicate rules` (`regression.log`), and the `qui-devices` service stays active.

Stock rows before and after adding the third rule, from [`before-gui.log`](before-gui.log):

```text
INITIAL_ROWS (2):
  row[0]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=False
  row[1]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=False
SELECTING_THIRD_DEVICE_ID='1209:0003:SN1003:u030101'
AFTER_ADD_ROWS (3), error_rows=2, modal_dialogs=1:
  row[0]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[1]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
  MODAL_DIALOG title='Duplicate rules'
```

The same step with the patched package, from [`after-gui.log`](after-gui.log):

```text
INITIAL_ROWS (2):
  row[0]: text='(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[1]: text='(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
SELECTING_THIRD_DEVICE_ID='1209:0003:SN1003:u030101'
AFTER_ADD_ROWS (3), error_rows=0, modal_dialogs=0:
  row[0]: text='(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[1]: text='(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
```

Stock after adding the third rule: both unplugged rules are marked and the **Duplicate rules** dialog is open.

![Stock 4.3.26-1: the Duplicate rules dialog after adding the third rule](before-duplicate-rules-error.png)

The patched package: the two unplugged rules show their device ids, and all three rules are saved.

![Patched 4.3.26-1.1: three rules, each with its own label](after-three-rules-saved.png)

Both screenshots are the full dom0 `:0` screen.

## How the test was run

1. Three USB devices with distinct `device_id`s were exposed from `sys-usb`: `1209:0001:SN1001:u030101`, `1209:0002:SN1002:u030101` and `1209:0003:SN1003:u030101`. The first two were assigned to `work` by device identity only, with `qvm-usb assign --device work sys-usb:2-1` and `sys-usb:3-1`. Then they were unplugged, while the third stayed plugged in. The logs are [`before-setup.log`](before-setup.log) and [`after-setup.log`](after-setup.log).
2. `qubes-global-config` was opened on `:0`, then **Device Assignments** and **Add new rule**. The plugged-in third device, `1209:0003:SN1003:u030101`, was selected, **Port** unchecked, `work` selected, and **OK** clicked. The logs are [`before-gui.log`](before-gui.log) and [`after-gui.log`](after-gui.log).
3. Unit tests and linters ran on `main` with the fix. [`ci-unit-lint.log`](ci-unit-lint.log) has `pytest qubes_config/tests/test_device_attachments.py qubes_config/tests/test_screenshots.py` with 37 passed and 1 skipped. It has no run of the 2 new tests on `main` without the fix. `black -l88 --check` passes after one reformat of the test file, `pylint --rcfile=.pylintrc` gives `10.00/10`, and `mypy` reports `Success: no issues found`.

## Environment

- Qubes OS 4.3.2 running nested under KVM (`KSM on at L0`, the outer host). No result here is a timing or memory figure.
- Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xorg `:0` Xfce session (`1280x800`).
- Packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`.
- Stock RPM: `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`. Patched RPM: `qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch` ([`rpm-install.log`](rpm-install.log)).

## Not covered

- Physical USB mass-storage drives. Emulated Linux `dummy_hcd` USB HID devices in `sys-usb` were used, and `qubes-global-config` reads the same `admin.vm.device.usb.Assigned` / `Available` records in both cases.

## Files

- [`before-setup.log`](before-setup.log), [`before-gui.log`](before-gui.log) and [`before-duplicate-rules-error.png`](before-duplicate-rules-error.png): the stock run.
- [`rpm-install.log`](rpm-install.log), [`after-setup.log`](after-setup.log), [`after-gui.log`](after-gui.log) and [`after-three-rules-saved.png`](after-three-rules-saved.png): the patched run.
- [`regression.log`](regression.log) and [`ci-unit-lint.log`](ci-unit-lint.log): the regression check, the unit tests and the linters.
- [`0001-global_config-distinguish-missing-device-assignment-.patch`](0001-global_config-distinguish-missing-device-assignment-.patch): the patch.

Models used: tests by Gemini 4 Carbon, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
