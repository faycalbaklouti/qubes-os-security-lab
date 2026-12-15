# Qube Settings: the "no strict reset" option of a PCI device is shown as off and can't be turned off

In Qube Settings, Devices, "Configure strict reset for PCI devices" never shows a device as selected, even when the device has `no-strict-reset` set. Unselecting it there changes nothing. So the option can be turned on in this window but not off again, and the window shows it as off while it is on. `qvm-pci` shows and changes it correctly.

This is [qubes-issues#5554](https://github.com/QubesOS/qubes-issues/issues/5554), reported by marmarek for R4.0 and closed without a fix when R4.0 reached end of life. It still happens with `qubes-manager-4.3.25-1` (Qubes OS 4.3.2) and the code is the same on `main`. A one-commit fix with two unit tests is in `patches/`.

No security impact was demonstrated: the option only changes when the dom0 user sets it. It is still worth fixing, because the window misreports an option that weakens device isolation and offers no way to undo it.

## Result

Three runs in one lab, in this order: the official package, a build of the same version plus the commit, and the official package again. The device is the emulated SMBus controller `dom0:00_1f.3`, assigned to a halted HVM qube with `qvm-device pci assign --required`; the assignment was read back from qubesd after each run.

| Case | Official 4.3.25-1 | With the commit | Official again |
|---|---|---|---|
| The device has `no-strict-reset=True`. Open the dialog. | not selected | selected | not selected |
| Unselect it, OK, Apply. | still `no-strict-reset=True` | the option is removed | still `no-strict-reset=True` |
| No option yet. Select, Apply, unselect, Apply, in one window. | set, and still set after the second Apply | set, then removed | set, and still set |

The first two rows, official package (`logs/1-official.log`):

```
$ asg.py show    # before the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
$ asg.py show    # after the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True
```

With the commit (`logs/2-with-the-commit.log`):

```
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', True)]
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
$ asg.py show    # after the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=-
```

The dialog for the device that has the option set, official package and with the commit:

![Official 4.3.25-1: the device with no-strict-reset set is not selected](shots/1-official-dialog.png)

![With the commit: the device is selected](shots/2-with-the-commit-dialog.png)

The official package again shows the same as the first run (`logs/3-official-again.log`, `shots/3-official-again-dialog.png`).

## Cause and fix

`define_strict_reset_devices()` stores the port ids of the devices that have the option with `:` (`00:1f.3`), and the dialog and `__apply_devices_tab__()` compare them with the port ids qubesd uses, with `_` (`00_1f.3`). The two never match, so the dialog starts with nothing selected, and an unselected device looks unchanged on Apply.

The commit (`patches/0001-settings-show-and-clear-the-no-strict-reset-option-o.patch`, on `main` 55a87fe7) keeps the port id as it is. When the option is turned off it removes it instead of storing `False`: qubesd up to 4.3.53 reads any stored value as on (qubes-issues#11357, fixed in qubes-core-admin 4.3.54). A stored value is read with the values qubesd accepts as on (`1`, `yes`, `true`, `on`). The window also records what it applied, so a second Apply in the same window compares against it (third row).

## What must keep working

Written before the run with the commit; each line was checked in all three runs.

| Behaviour | Check | Result with the commit |
|---|---|---|
| Turning the option on in the dialog | `strict-on`, first Apply | `no-strict-reset=True` is stored, as on the official package |
| Adding a PCI device with "no strict reset" chosen, then removing the device | `devices-normal` | stored with the option, then removed, as on the official package |
| Saving another setting in the same window | `prohibit` (Advanced tab, "Prohibit start", OK) | saved with the default rationale, as on the official package |

## Unit tests

The commit adds two tests to `qubesmanager/tests/test_vm_settings.py`. In a Fedora 41 container they fail on `main` with only the tests added, pass with the commit, and fail again when the fix is reverted and the tests kept (`logs/unit-tests.log`):

```
=== qubes-manager: the PR's new tests on testonly
FAILED qubesmanager/tests/test_vm_settings.py::test_605_device_no_strict_reset[test-pci-dev]
FAILED qubesmanager/tests/test_vm_settings.py::test_606_device_no_strict_reset_false[test-pci-dev]
2 failed, 291 deselected, 9 warnings
=== qubes-manager: the PR's new tests on pr
2 passed, 291 deselected, 9 warnings
=== qubes-manager: the PR's new tests on pr-reverted
2 failed, 291 deselected, 9 warnings
=== qubes-manager: full suite qubesmanager/tests/test_vm_settings.py on main
291 passed, 9 warnings
=== qubes-manager: full suite qubesmanager/tests/test_vm_settings.py on pr
293 passed, 9 warnings
```

The branch merges into every open pull request of the repository without adding a conflict; the three that already conflict with `main` keep the same conflicts (`logs/merge-check.log`). The commit also cherry-picks onto `release4.3` without conflicts; there the settings tests go from 280 to 282 passed.

## How it was tested

Qubes OS 4.3.2 in a nested lab (QEMU/KVM; KSM is on at the outer host and off in the lab's dom0; nothing here depends on timing or memory accounting): Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. On 14 Dec 2026 `qubes-manager-4.3.25-1.fc41` is the newest build in the 4.3 `current` and `current-testing` repositories and `security-testing` has none. The lab runs the official signed package (`rpm -K` and `rpm -V` in `logs/packages.log`).

The build with the commit is `qubes-manager-4.3.25-1.0.u14r2pr.fc41`: tag `v4.3.25-1` (15f8d8e1) plus the change to `settings.py`, built from the package's own spec file in a Fedora 41 container and installed with `rpm -U`. `main` needs a newer `python3-qubesadmin` than 4.3.2 has, so the live run used the 4.3 tag; the change to `settings.py` has the same patch id on both. The test build differs from the official package only in `settings.py` and in the generated Qt resource module, whose file timestamps differ (`logs/packages.log`). After the runs the official package was put back and `rpm -V` reports no differences.

Qube Settings ran in a real XFCE session on dom0's display against the real qubesd. A script (`scripts/t02.py`) opened the installed settings window in that session and pressed its buttons through Qt, so there was no pointer input. Message boxes were written to the log. The screenshots are full-screen captures of the lab display, taken from the host.

## Not covered

Starting a qube with the device: the lab has no IOMMU, so a PCI device can't be passed through. The bug is in how the window reads and writes the assignment, which was read back from qubesd. Pointer input. `qubes-core-dom0` 4.3.55 from `current-testing` (the lab has 4.3.53 from `current`); by its code it doesn't change the window's behaviour, because the official package never writes `False` in these cases and the commit removes the option. `main` was not run live.

## Files

- `logs/1-official.log`, `logs/2-with-the-commit.log`, `logs/3-official-again.log`: the three runs
- `logs/packages.log`: package versions, signatures, the swaps, the payload comparison and the final `rpm -V`
- `logs/unit-tests.log`, `logs/merge-check.log`
- `patches/`: the commit as made on `main`
- `scripts/`: the driver, its wrapper, the lab setup and chain, and the build, unit, payload and merge checks
- `shots/`: the dialog in the three runs
