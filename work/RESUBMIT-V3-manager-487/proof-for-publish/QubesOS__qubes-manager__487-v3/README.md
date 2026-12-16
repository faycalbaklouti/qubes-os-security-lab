# Qube Settings: show and clear the PCI "no strict reset" option (qubes-manager#487, rewritten)

Pull request: https://github.com/QubesOS/qubes-manager/pull/487 (closed on 15 Dec 2026). Issue:
https://github.com/QubesOS/qubes-issues/issues/5554. Patch: [final.patch](final.patch) (two commits on upstream
`main` 55a87fe7ae5d: the fix, then the tests; tree `3152a54e64916d7acb9bda7a7c82220e595b2737`).

## Status

This rewrite was tested live on Qubes OS 4.3.2 (below) but did not pass its last internal code review: with a
port-wide assignment of a port that has no device at all, the row's device carries no id, so the rewrite's rule for
missing devices doesn't map the assignment to its row (the official package can at least turn the option on for
such a row). The one-condition fix for that point, with its test, is [final-r3.patch](final-r3.patch) (tree
`510338a977a8c5498bfcbdc2576ff0cffa844492`; it passes the repository's CI and the test arms, and has not been
reviewed or run live). Because the review rounds for this PR are used up, the maintainer was not asked to reopen
it; the rewrite stays here. See [What breaks](#what-breaks) for the problem and [Known limit](#known-limit) for
the rest.

## What breaks

In Qube Settings, Devices, "Configure strict reset for PCI devices" opens a dialog that never shows a device as
selected, even when its assignment has `no-strict-reset` set. Unselecting a device there and pressing Apply changes
nothing, so the option can be turned on in this window but not off. The window stores the port ids of those devices
as `00:1f.3` and compares them with the `00_1f.3` form the device list uses, so nothing ever matches.

## What the change does

The window keeps the choice per device instead of per port. It marks the rows of the devices tab whose assignment
has the option (reading the stored value the way qubesd does, so a stored `False` shows as off), the dialog and
Apply compare the devices of the rows, Apply writes the choice to each assignment of the device whose stored option
differs, removes the option instead of storing `False` (which qubesd before qubes-core-admin 4.3.54 reads as on), and
after Apply the window reads the choice back, so a second change in the same window works. A device added in place
of a missing one doesn't inherit the missing device's choice, missing devices at one port keep their own choice,
and a device-only assignment that matches two devices marks both. One rule says which assignments carry a
device's choice: a present device has every assignment that matches it, and the row of a missing device has its own
assignment only, because a port-wide assignment of its port belongs to the device now at that port. How Apply
creates and removes assignments is not changed.

The fix commit changes `qubesmanager/settings.py` and `qubesmanager/device_list.py` (57 lines added, 30 removed);
the tests commit adds five tests to `qubesmanager/tests/test_vm_settings.py`.

## Live test on Qubes OS 4.3.2

Bare-metal Qubes OS 4.3.2 (dom0 kernel 6.18.66-2, Xen 4.19.6, the real Xorg display `:0`, no kernel samepage
merging). Three runs with the same eight scenarios: the official `qubes-manager-4.3.25-1.fc41` package, then
`qubes-manager-4.3.25-1.0.v3487r9` (the tag `v4.3.25-1` plus the two commits, built from the repository's own spec
file; the same added and removed lines as on `main`), then the official package again
([logs/setup.log](logs/setup.log), [logs/install-test.log](logs/install-test.log), [logs/restore.log](logs/restore.log),
[logs/teardown.log](logs/teardown.log): the official RPM is signature-checked on dom0 and its header equals the
installed package's; `rpm -V qubes-manager` is clean at the end). A run fails when a scenario's setup command fails,
leaves fewer assignments than the scenario needs, or the driver exits with an error; all three runs passed
([logs/result.log](logs/result.log)).

The throwaway qube is a halted HVM ("test-hvm" below; it carries a lab name in the raw logs and screenshots) that
is never started; the assignments are qubesd records only. The test device is the SMBus controller at `00_1f.4`; the
device-only case uses the two identical X550 network controllers; the missing device is a made-up device id at the
SMBus controller's port. A script inside the user's session presses the window's buttons through the Qt API (no
pointer input) and reads the assignments back from qubesd after each Apply.

| Scenario | Official package ([log](logs/1-official.log)) | With the commits ([log](logs/2-with-the-commits.log)) | Official again ([log](logs/3-official-again.log)) |
|---|---|---|---|
| Device assigned with `no-strict-reset=True`; open the dialog, unselect, Apply | dialog shows it unselected; after Apply the option is still `True` | dialog shows it selected; after Apply the option is gone | as the first run |
| Device assigned without the option; select, Apply, unselect, Apply | second dialog shows it selected, second Apply leaves `True` | first Apply sets `True`, second dialog shows it selected, second Apply removes the option | as the first run |
| A port-wide assignment without the option and a device-specific one with it, for the same device; unselect, Apply | dialog shows it unselected; the device-specific assignment keeps `True` | dialog shows it selected; Apply removes the option from the device-specific assignment and leaves the port-wide one alone | as the first run |
| Only a missing device's assignment has the option; add the device now at that port, Apply | new assignment without the option | new assignment without the option, dialog shows it unselected | as the first run |
| A port-wide assignment of the SMBus controller and the assignment of a missing device at the same port; select only the missing device, Apply | the port-wide assignment of the present device gets `True`; the dialog then shows both rows selected | the missing device's own assignment gets `True`, the port-wide one is unchanged; the dialog shows only that row selected | as the first run |
| Device-only assignment with the option matching two identical NICs; open the dialog | window opens, neither row selected | window opens, both rows selected | as the first run |
| Normal use: add a device with "no strict reset", Apply, remove it, Apply | works | works the same | works |
| Normal use: tick "Prohibit start" on the Advanced tab, OK | works | works the same | works |

Decisive lines, with the commits:

```
=== strict-off: PCI device assigned with no-strict-reset=True; untick it in Qube Settings, Apply
  strict-reset dialog (1) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', True)]
  assignments after Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=-
=== strict-on: PCI device assigned with strict reset; tick no-strict-reset, Apply, untick, Apply
  assignments after the first Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=no-strict-reset=True
  strict-reset dialog (2) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', True)]
  assignments after the second Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=-
=== two-assignments: a port-wide assignment without the option and a device-specific one with it, for the same device; untick it in Qube Settings, Apply
  strict-reset dialog (1) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', True)]
  assignments after Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:* mode=required options=-
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=-
=== replace: only the assignment of a device that is gone has no-strict-reset=True; replace it with the device now at that port, Apply
  assignments after the replacement (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:* mode=required options=-
  strict-reset dialog (after-replacement) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', False)]
=== lost-at-port: a port-wide assignment of the SMBus controller and the assignment of a device that is gone from the same port; select only the row of the device that is gone, Apply
  in the dialog: select-unknown; selected now ['00:1f.4 ?******: unknown vendor unknown pci device']; pressing OK
  assignments after Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:* mode=required options=-
    test-hvm pci dom0:00_1f.4:0x1111:0x2222::p0c0500 mode=required options=no-strict-reset=True
  strict-reset dialog (2) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', False), ('00:1f.4 ?******: unknown vendor unknown pci device', True)]
=== device-only: a device-only assignment with no-strict-reset=True that matches two identical network controllers; open the dialog
  strict-reset dialog (device-only) lists (device, selected): [('00:1b.0 -> 00:00.0 Network: Intel Corporation Ethernet Controller X550', True), ('00:1b.0 -> 00:00.1 Network: Intel Corporation Ethernet Controller X550', True)]
```

The same lines with the official package:

```
=== strict-off: PCI device assigned with no-strict-reset=True; untick it in Qube Settings, Apply
  strict-reset dialog (1) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', False)]
  assignments after Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=no-strict-reset=True
=== lost-at-port: a port-wide assignment of the SMBus controller and the assignment of a device that is gone from the same port; select only the row of the device that is gone, Apply
  assignments after Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:* mode=required options=no-strict-reset=True
    test-hvm pci dom0:00_1f.4:0x1111:0x2222::p0c0500 mode=required options=-
  strict-reset dialog (2) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', True), ('00:1f.4 ?******: unknown vendor unknown pci device', True)]
=== device-only: a device-only assignment with no-strict-reset=True that matches two identical network controllers; open the dialog
  strict-reset dialog (device-only) lists (device, selected): [('00:1b.0 -> 00:00.0 Network: Intel Corporation Ethernet Controller X550', False), ('00:1b.0 -> 00:00.1 Network: Intel Corporation Ethernet Controller X550', False)]
```

(The raw logs show the qube under its lab name.)

### Screenshots (whole dom0 display, 1024x768)

The dialog for a device whose assignment has the option set, official package (not shown as selected) and with the
commits (shown as selected):

![official package: the SMBus device is listed but not selected](shots/stock1-strict-off-strict-reset-dialog-1.png)

![with the commits: the SMBus device is shown selected](shots/v3-strict-off-strict-reset-dialog-1.png)

After choosing the option for the missing device at the SMBus controller's port and pressing Apply, official package
(both rows end up selected) and with the commits (only the missing device):

![official package: both rows selected after Apply](shots/stock1-lost-at-port-strict-reset-dialog-2.png)

![with the commits: only the missing device selected after Apply](shots/v3-lost-at-port-strict-reset-dialog-2.png)

All 27 screenshots (nine per run) are in [shots/](shots/).

### Not tested live

Starting the qube with the device attached (the assignments were read back from qubesd instead), and pointer input
(a script pressed the buttons). Two cases are not changed by this patch and behave as on `main`: Apply with a
device-only assignment that matches several devices (the removal pass of the existing code can't map such an
assignment to one device, so the live scenario opens the dialog and presses Cancel), and a missing device at a
port with no device at all (the client gives its row a placeholder device id, so Apply doesn't find its
assignment; qubesd on this host refuses to create such an assignment, so there is no live scenario for it).

## Unit tests and lint

The repository's CI jobs in a Fedora 41 container set up like `.gitlab-ci.yml` ([ci-final.log](ci-final.log),
[ci-main.log](ci-main.log)): pylint 10.00/10; `run-tests.sh` 427 passed and 1 skipped (`main`: 422 passed and 1
skipped); the screenshots job passed. The five new tests ([arms.log](arms.log)): `test_605` (the device shows
selected; unselecting and Apply remove the option; selecting again and Apply in the same window set it),
`test_606` (a port-wide assignment without the option next to a device-specific one with it: clearing rewrites only
the one with the option), `test_607` (a device added in place of a missing one gets an assignment without the
option), `test_608` (a device-only assignment that matches two devices marks both), `test_609` (three missing
devices at one port share a label and keep their own choice; a stored `False` shows as off; selecting one of them
writes its own assignment, not the port-wide assignment of the present device, and the read-back marks that row
only). All five fail on `main` with these tests and pass with the fix; the closed PR head's per-port code fails
`test_606` to `test_609`; the previous revision of this rewrite, which let a port-wide assignment stand for a
missing device's row, fails `test_609` ([arm-prev-tree-609.log](arm-prev-tree-609.log)).

## Known limit

With qubesd before qubes-core-admin 4.3.54 (the lab's dom0 runs 4.3.53), an existing stored `False` shows as off here
while that qubesd applies the option; selecting the device and Apply writes `True`, which every version reads as on.

## Models

Models used: finding by Gemini 4 Carbon in an earlier audit lane (the problem was also reported by marmarek in qubes-issues#5554), the closed PR head's code (not kept) by Claude Opus 5.5, plan, fix, tests, test scripts and this page by Claude Fable 5.1, plan, patch and final-tree code reviews by GPT 6.3 Astra (the last one found the open point above), no PR text written for this state.

Written with AI assistance: the models above wrote the code, the tests, the test scripts and this page and reviewed them, the live runs, screenshots and package checks were run by those scripts on a real Qubes OS 4.3.2 system and read by the author model, and nothing was checked by hand.
