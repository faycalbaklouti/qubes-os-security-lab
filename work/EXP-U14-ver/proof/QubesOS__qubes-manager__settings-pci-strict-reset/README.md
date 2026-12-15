# Qube Settings: the "no strict reset" option of a PCI device can't be turned off again

In Qube Settings, Devices, "Configure strict reset for PCI devices" shows a device that has `no-strict-reset` set as not selected. Unselecting it changes nothing. So the option can be turned on in this dialog but not off again, and the dialog shows it as off while it is on. `qvm-pci` still works for both.

No user has reported this, so it stays in this tracker and was not sent upstream. No security impact was demonstrated: the option only changes when the dom0 user sets it. It is still worth fixing because the dialog misreports an option that weakens device isolation.

## Before and after

Stock is `qubes-manager-4.3.25-1.fc41`. "With the fix" is a test build of the same version that contains the commit in `patches/`. The device is the emulated SMBus controller `dom0:00_1f.3`, assigned to a halted HVM qube with `qvm-device pci assign --required`.

| Case | Stock 4.3.25 | With the fix |
|---|---|---|
| Device assigned with `no-strict-reset=True`. Open the dialog. | The device is not selected. | The device is selected. |
| Unselect it, OK, Apply. | Still `no-strict-reset=True`. | The option is removed. |
| Device assigned without the option. Select it, Apply, unselect it, Apply, all in one window. | `no-strict-reset=True` after the first Apply and still after the second. | Set after the first Apply, removed after the second. |

Stock (`logs/before-4.3.25.log`):

```
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
$ asg.py show    # after the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True
```

With the fix (`logs/after-fix.log`):

```
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', True)]
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
$ asg.py show    # after the GUI run
  e2e-u14-hvm    pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=-
```

The dialog for a device that has the option set, on stock and with the fix:

![Stock: the device with no-strict-reset set is not highlighted](shots/before-strict-off-strict-reset-dialog-1.png)

![With the fix: the device is highlighted](shots/after-strict-off-strict-reset-dialog-1.png)

## Cause and fix

The settings window keeps the list of devices that have the option with `:` in the port id (`00:1f.3`) and compares it with port ids that use `_` (`00_1f.3`). The two never match. The commit keeps the port id as it is, removes the option instead of storing `False`, reads the stored value the way qubesd does, and remembers the applied state so that a second Apply compares against it. It is made on upstream `main` (`55a87fe7`) and applies unchanged to `v4.3.25-1`.

## Checks

Turning the option on works before and after (first Apply of the third case).

The upstream tests of the settings window pass with and without the commits: 291 on `main`, 280 on `v4.3.25-1` (`logs/unit-tests.log`). They ran on trees that contain all three commits. Of the two regression tests written for this during the audit (`scripts/test_strict_reset.py`), the first fails on `main` and passes with the commit. The second still fails at its last step, where it calls an initialisation function a second time, which the window never does.

## How it was tested

Qubes OS 4.3.2 in a nested lab (QEMU/KVM, KSM on at the outer host): Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. Stock is the official signed `qubes-manager-4.3.25-1.fc41` package. On 13 Dec 2026 it is the newest build in the 4.3 `current` and `current-testing` repositories, and `security-testing` has none. The fix build is `qubes-manager-4.3.25-1.0.u14fix.fc41`: tag `v4.3.25-1` (`15f8d8e1`) plus three commits, built from the package's own spec file in a Fedora 41 container and installed with `rpm -U` (`logs/install.log`). The three are the ones in `patches/` here and in the other record for this package, [search box and "Prohibit start"](../QubesOS__qubes-manager__settings-search-prohibit-start/README.md). The official packages were put back afterwards and `rpm -V` reports no differences.

Qube Settings ran in a real XFCE session on dom0's display against the real qubesd. A script (`scripts/t02.py`) opened the tool's own settings window in that session and pressed its buttons through Qt, so there was no pointer input. Message boxes were written to the log and closed by the script. The screenshots are full-screen captures of the lab display, taken from the host.

## Not covered

Starting the qube with the device. The lab has no IOMMU, so a PCI device can't be passed through there. The bug is in how the dialog reads and writes the assignment, and the assignment was read back from qubesd. Mouse and keyboard input. `qubes-core-dom0` 4.3.55 from `current-testing` (the lab has 4.3.53).

## Files

- `logs/before-4.3.25.log`, `logs/after-fix.log`: the three cases on stock and with the fix
- `logs/install.log`, `logs/unit-tests.log`
- `patches/`: the commit
- `scripts/`: the driver, its wrapper and the helper that lists assignments
- `shots/`: the two screenshots above
