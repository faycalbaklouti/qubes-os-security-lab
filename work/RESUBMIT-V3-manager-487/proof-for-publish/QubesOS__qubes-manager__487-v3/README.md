# Qube Settings: show and clear the PCI "no strict reset" option (qubes-manager#487, rewritten)

Pull request: https://github.com/QubesOS/qubes-manager/pull/487 (closed on 15 Dec 2026; this rewrite is proposed for
it). Issue: https://github.com/QubesOS/qubes-issues/issues/5554. Patch: [final.patch](final.patch) (two commits on
upstream `main` 55a87fe7ae5d: the fix, then the tests; tree `03259baa8a04fe0b58290c3e47a224298d271055`).

## What breaks

In Qube Settings, Devices, "Configure strict reset for PCI devices" opens a dialog that never shows a device as
selected, even when its assignment has `no-strict-reset` set. Unselecting a device there and pressing Apply changes
nothing, so the option can be turned on in this window but not off. The window stores the port ids of those devices
as `00:1f.3` and compares them with the `00_1f.3` form the device list uses, so nothing ever matches.

## What the change does

The window keeps the choice per device instead of per port. It marks the rows of the devices tab whose assignment
has the option (reading the stored value the way qubesd does, so a stored `False` shows as off), the dialog and
Apply compare devices, Apply removes the option instead of storing `False` (which qubesd before qubes-core-admin
4.3.54 reads as on), and after Apply the window keeps what it applied, so a second change in the same window works.
A device added in place of a missing one doesn't inherit the missing device's choice, and a device-only assignment
that matches two devices marks both (the option belongs to that one assignment, so clearing one row clears it for
both). The row of a missing device is built from its assignment's port and device id, so Apply finds the assignment
again instead of writing a new one for the port. One rule decides which assignments a row stands for (a present
device: every assignment that matches it; a missing device's row: its own assignment only), and Apply uses it to
find, rewrite and remove assignments, so a device-only assignment with several devices no longer raises and is
written once.

## Live test on Qubes OS 4.3.2

Bare-metal Qubes OS 4.3.2 (dom0 kernel 6.18.66-2, Xen 4.19.6, the real Xorg display `:0`). Three runs with
the same six scenarios: the official `qubes-manager-4.3.25-1.fc41` package, then `qubes-manager-4.3.25-1.0.v3487r3`
(the tag `v4.3.25-1` plus the two commits, built from the repository's own spec file; same added and removed lines as
on `main`), then the official package again ([logs/setup.log](logs/setup.log), [logs/install-test.log](logs/install-test.log),
[logs/restore.log](logs/restore.log), [logs/teardown.log](logs/teardown.log): the official RPM is signature-checked
on dom0 and its header equals the installed package's; `rpm -V qubes-manager` is clean at the end).

The throwaway qube is a halted HVM ("test-hvm" below; it carries a lab name in the raw logs and screenshots) that
is never started; the assignments are qubesd records only. The test device is the SMBus controller at `00_1f.4`; the
device-only case uses the two identical X550 network controllers. A script inside the user's session presses the
window's buttons through the Qt API (no pointer input) and reads the assignments back from qubesd after each Apply.

| Scenario | Official package ([log](logs/1-official.log)) | With the commits ([log](logs/2-with-the-commits.log)) | Official again ([log](logs/3-official-again.log)) |
|---|---|---|---|
| Device assigned with `no-strict-reset=True`; open the dialog, unselect, Apply | dialog shows it unselected; after Apply the option is still `True` | dialog shows it selected; after Apply the option is gone | as the first run |
| Device assigned without the option; select, Apply, unselect, Apply | second dialog shows it selected, second Apply leaves `True` | second Apply removes the option | as the first run |
| Only a missing device's assignment has the option; add the device now at that port, Apply | new assignment without the option | new assignment without the option, dialog shows it unselected | as the first run |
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
=== replace: only the assignment of a device that is gone has no-strict-reset=True; replace it with the device now at that port, Apply
  assignments after the replacement (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:* mode=required options=-
  strict-reset dialog (after-replacement) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', False)]
=== device-only: a device-only assignment with no-strict-reset=True that matches two identical network controllers; open the dialog
  strict-reset dialog (device-only) lists (device, selected): [('00:1b.0 -> 00:00.0 Network: Intel Corporation Ethernet Controller X550', True), ('00:1b.0 -> 00:00.1 Network: Intel Corporation Ethernet Controller X550', True)]
```

The same lines with the official package:

```
=== strict-off: PCI device assigned with no-strict-reset=True; untick it in Qube Settings, Apply
  strict-reset dialog (1) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', False)]
  assignments after Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=no-strict-reset=True
=== device-only: a device-only assignment with no-strict-reset=True that matches two identical network controllers; open the dialog
  strict-reset dialog (device-only) lists (device, selected): [('00:1b.0 -> 00:00.0 Network: Intel Corporation Ethernet Controller X550', False), ('00:1b.0 -> 00:00.1 Network: Intel Corporation Ethernet Controller X550', False)]
```

(The raw logs show the qube under its lab name.)

### Screenshots (whole dom0 display, 1024x768)

The dialog for a device whose assignment has the option set, official package (not shown as selected) and with the
commits (shown as selected):

![official package: the SMBus device is listed but not selected](shots/stock1-strict-off-strict-reset-dialog-1.png)

![with the commits: the SMBus device is shown selected](shots/v3-strict-off-strict-reset-dialog-1.png)

The device-only assignment that matches both X550 controllers, with the commits:

![with the commits: both X550 rows selected](shots/v3-device-only-strict-reset-dialog-device-only.png)

All 18 screenshots (six per run) are in [shots/](shots/).

### Not tested live

Starting the qube with the device attached (the assignments were read back from qubesd instead), and pointer input
(a script pressed the buttons). Apply with a device-only assignment that matches several devices is covered by
`test_608` only; the live scenario opens the dialog and presses Cancel.

## Unit tests and lint

The repository's CI jobs in a Fedora 41 container set up like `.gitlab-ci.yml` ([ci-final.log](ci-final.log),
[ci-main.log](ci-main.log)): pylint 10.00/10; `run-tests.sh` 426 passed and 1 skipped (`main`: 422 passed and 1
skipped); the screenshots job passed. The four new tests ([arms.log](arms.log)): `test_605` (show and clear),
`test_608` (a device-only assignment marks both of its rows; clearing one row and Apply removes the option; a change
of both rows writes the assignment once) and `test_609` (two lost devices with one label keep their own choice; a
lost device at an empty port keeps its assignment on Apply; a stored `False` shows as off; removing a present
device removes only the port-wide assignment of its port) fail on `main` and with the fix reverted; `test_607` (a
device added in place of a missing one gets no option) fails with the closed PR head's per-port code; `test_609`
also fails with a plain truthiness read, with the lost row built the old way (`ass.device`) and with a removal rule
that lets a port-wide assignment claim a missing device's row; `test_608` fails without the record of rewritten
assignments.

## Known limit

With qubesd before qubes-core-admin 4.3.54 (the lab's dom0 runs 4.3.53), an existing stored `False` shows as off here
while that qubesd applies the option; selecting the device and Apply writes `True`, which every version reads as on.
Two defects of `main` found on the way are fixed by the same change: Apply wrote a new port assignment for a lost
device at a port with no device ([scratch-empty-port.log](scratch-empty-port.log)), and Apply raised `ProtocolError`
for a device-only assignment that matches several devices.

## Models

Models used: finding by Gemini 4 Carbon in an earlier audit lane (the problem was also reported by marmarek in qubes-issues#5554), the closed PR head's code (not kept) by Claude Opus 5.5, plan, fix, tests, test scripts and this page by Claude Fable 5.1 (the session continued on another route of the same model after a provider fallback), plan, patch and final-tree reviews by GPT 6.3 Astra, PR description and reopen request by PROSE_WRITER, cut-only review and reader test by PROSE_CRITIC.

Written with AI assistance: the models above wrote the code, the tests, the test scripts and this page and reviewed them, the live runs, screenshots and package checks were run by those scripts on a real Qubes OS 4.3.2 system and read by the author model, and nothing was checked by hand.
