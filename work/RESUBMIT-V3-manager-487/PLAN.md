# Plan: QubesOS/qubes-manager#487, rewritten with the strict reset choice kept per device

PR: "settings: show and clear the PCI no-strict-reset option [bug:low]". Closed by marmarta on 15 Dec
("the description of this pull request is unreadable, the comment inside is incomprehensible ... reopen once
you rewrite this"). Base: upstream `main` 55a87fe7ae5d (unchanged since 8 Dec). PR head
54f38f00efae626371c39906ca128df7223b0935 (one commit, fix and tests together). Author of this plan and of
the code: Claude Fable 5.1 (the writer gate's answer today). Nothing is pushed to the PR branch while it is
closed; the body is edited in place and a reopen is asked for.

## Problem

In Qube Settings, Devices, "Configure strict reset for PCI devices" opens a dialog that never shows a
device as selected, even when its assignment has `no-strict-reset` set, and unselecting a device there
changes nothing (QubesOS/qubes-issues#5554, marmarek). Cause: `define_strict_reset_devices()` stores the
port ids as `00:1f.3` while the dialog and Apply compare `00_1f.3`.

## What the earlier revisions got wrong

- PR head (and the round-2 to round-4 tree of RESUBMIT-V3-manager): keeps the raw port id. The shape
  reviewer held it three times: the record is then per port, so a device that replaces another at the same
  port inherits the old device's choice when the user adds it (reproduced live, w2 `live/2a-pr-head.log`).
  The dialog asks "Which PCI devices should use the no strict reset option?", so the choice is per device.
- RESUBMIT-CODE-manager-w2 revision (per device): `define_strict_reset_devices()` called
  `assignment.device`, which raises `ProtocolError` at window open for a device-only assignment
  (`port_id='*'`) that matches several devices, and made extra `Available` calls. Its dialog kept a dict
  keyed by the row text, so two lost devices at one port (same label) swapped choices on OK.

## Options

A. Per device, matched through the rows the tab already built (chosen). The window's two lists hold the
   device objects shown in "Devices always connected to this qube" (`DevListWidgetItem.dev`: the dom0
   device, or `UnknownDevice` for a lost one). `define_strict_reset_devices()` takes each assignment
   whose option is set (qubesd's rule: `1`, `yes`, `true`, `on`, any case) and marks the rows it `matches()`, or,
   when none does (a lost device at an empty port carries the client's placeholder id), the row the tab built from
   it (`assignment.device`, which cannot raise once no row matched). No `assignment.device` call, no new Admin API call: `matches()` only compares
   backend, port and device id. The dialog maps a row back to its device by position
   (`self.device_list.row(item)` into `dev_list.selected_list`), so the row-text dict goes away. Apply
   compares devices (`dev in list`, `VirtualDevice.__eq__`: port and device id) where it compared port ids,
   writes `True` or removes the option (never `False`), and afterwards records what qubesd now has: the
   chosen devices that are still in the list.
B. Per port (PR head). Rejected: the inherited choice above; held three times.
C. Per assignment object. Rejected: the dialog rows are devices, so each list would need a row-to-
   assignment map that Apply already computes with `matches()`; more code for the same result.
D. Per device through `assignment.device` (w2). Rejected: the two failures above.

## Owner note (C1.2)

1. Owner: `VMSettingsWindow` keeps the strict reset record: `define_strict_reset_devices()` fills
   `current_strict_reset_list` (what qubesd has) and `new_strict_reset_list` (what the user wants),
   `PCIDeviceListWindow` edits the second in place, `__apply_devices_tab__()` writes the difference.
2. Existing helpers reused: `DeviceAssignment.matches()` (already used by the tab to place each dom0
   device and to find a device's assignments on Apply), `VirtualDevice.__eq__` (already used by
   `ass.device not in new_devs` on Apply), `DevListWidgetItem.dev` (every row carries its device).
3. Siblings: `__init_devices_tab__()` and `__apply_devices_tab__()` identify rows by device; only the
   strict reset record used port ids.
4. Places changed: `define_strict_reset_devices()`, `__apply_devices_tab__()` (three comparisons, the
   option write, the record after Apply), `PCIDeviceListWindow.fill_device_list()` and
   `save_and_apply()`; tests next to `test_604`.

Duplication count (C3.7): row-to-device identity: 2 forms on base (`port_id` with `:` and with `_`),
1 on head (the device). Matching an assignment to a row: `matches()` in 2 places on base, 3 on head
(the strict reset reader joins the two existing users; no new way of matching).

## Behaviour after the change

- The dialog shows selected the devices whose assignment has the option on (marmarek's expected result).
- Unselecting and Apply removes the option from the assignment (unassign and assign again, as the code
  already does), selecting writes `True`; a second change in the same window is seen.
- A device added in place of a missing one doesn't inherit the missing device's choice: the lost row is an
  `UnknownDevice` with the old device id, which the new device doesn't match. A port-wide assignment made by
  Qube Settings (`device_id='*'`) keeps its scope and matches whatever device is at the port, by design.
- A device-only assignment matching several devices: every matching row shows selected and the window
  opens (no `assignment.device`).
- Two lost devices at one port with the same label keep their own choice (rows are mapped by position).
- A device removed and applied in one window drops out of the record; adding it back starts without the
  option, as it does after reopening the window.

## Commits (C4.7)

1. `settings: show and clear the PCI no-strict-reset option` (fix, `settings.py` and `device_list.py`).
2. `tests: cover the PCI no-strict-reset option in Qube Settings`: show and clear with a second Apply,
   stored `False` shown as off, replacement at the same port, device-only assignment matching two devices,
   two lost devices with one label. Every test is red with commit 1 reverted except where noted in the
   arms log.

## Verification

CI as `.gitlab-ci.yml` runs it (pylint, `make ui res`, `xvfb-run ./run-tests.sh`, screenshots job) in the
Fedora 41 CI image; three arms per test. Live on bare-metal Qubes OS 4.3.2 (KSM off, real Xorg `:0`):
official package, package with these commits (built from the repository's spec), official again; cases:
show and clear, second Apply, replacement at the same port, adding a device with the option and removing
it, saving another tab; whole-screen screenshots of `:0`, visually checked. Then patch round 2, shape
round 3 on the final tree, bundle, FACTS.md, PR body and reopen request by `prose_writer.py`, cut-only
rounds, style-check, two judge items.

## After round 1

Four blocking points answered in RESPONSES-round-1.md: the empty-port row (fixed in the reader, `test_610`), the
multi-match Apply (on `main`, own item), the replacement wording (narrowed), and where the reviewer reads the diff
(proof page, named in the reopen request). Tree after the round: 8ac2478fdb6f771197ed9aaca2e34fc6a556901e.

## After round 2

Three blocking points answered in RESPONSES-round-2.md. The row of a missing device is built from its assignment's
port and device id (the client's lookup gives a placeholder id at an empty port, so Apply wrote a new port assignment,
on `main` too); the removal loop matches assignments to rows (no `ass.device`, so no `ProtocolError` for a shared
assignment); after Apply the window reads the choice back from qubesd; the read rule is stated by version. Tree after
the round: 1d667fb1f79ab18f0e200e90bbe879ccf3bd1f08 (fix e92eeda, tests f8f5e0e).
