# Global Config: device assignment rules of different modes or backend qubes are merged into one row

In Global Config, under Device Assignments, an "attach automatically" rule and an "ask to attach" rule for the same device are shown as one "will attach automatically" row. Editing that row and saving turns the "ask" rule into "attach automatically". Rules for devices that have the same port and device id in two different backend qubes are merged the same way, and saving can point one qube's rule at the other backend's device. Five smaller problems on the same page are listed below.

Found by reading the code; no user has reported it. It stays in this tracker, as marmarek asked on qubes-devel for problems that only code analysis found. No security impact was demonstrated: every case needs the dom0 user to edit and save a rule in Global Config.

## How to see it

On Qubes OS 4.3.2 with `qubes-desktop-linux-manager-4.3.26-1`, with a block device `sys-usb:sda` (any device works) and two qubes `work` and `personal`:

```
qvm-device block assign work sys-usb:sda
qvm-device block assign --ask personal sys-usb:sda
qubes-global-config        # Device Assignments
```

There is a single row "... will attach automatically to work, personal". Edit it (for example add a third qube), save, and run `qvm-device block list --assignments`: `personal` is now `auto-attach`.

## Still in current code

`QubesOS/qubes-desktop-linux-manager` `main` at `364dc8a94d3d` (14 Dec 2026), the same in the shipped 4.3.26:

| Problem | Where |
|---|---|
| Rows are keyed by device id, port id and options only, without the backend qube and the mode | `qubes_config/global_config/device_attachments.py:954-961` (`assignment_id()`) |
| Unticking "Read-only" doesn't remove the option on save | `device_attachments.py:771-775` (`AssignmentWrapper.save()`) |
| A rule made with `qvm-device --ro` (stored as `read-only=yes`) is shown unticked, because only the value `True` counts | `device_attachments.py:702-706` |
| Two devices with the same device id: only one is in the device list, and editing the other one's rule fails | `qubes_config/global_config/device_widgets.py:218` |
| Double-clicking a rule whose Edit button is disabled (a rule for dom0) opens the edit dialog anyway | `device_widgets.py:277-280` (`edit_rule()`) |
| Removing a rule and adding a new one for the same device and qube fails on save ("already assigned") | `device_widgets.py:296-306` (`save()` handles removed rows last) |

## Fix

Five commits on `main`, one per problem (the read-only option and its reading are one commit, because removing the option without reading `yes` correctly would make `--ro` devices writable on the first edit). They are in the proof folder's `patches/`.

## Test results

Three runs in a nested Qubes OS 4.3.2 lab, in this order: the official `qubes-desktop-linux-manager-4.3.26-1`, a build of the same version with the commits, and the official package again (KSM was on at the outer host; nothing here depends on it). Global Config ran in the real XFCE session against the real qubesd; a script drove its buttons through GTK. Results were read back from qubesd.

| Case | Official 4.3.26-1 | With the commits | Official again |
|---|---|---|---|
| auto-attach + ask rule for one device; add a qube to the row, save | one row; `personal` becomes `auto-attach` | two rows; the ask rule is kept | as in the first run |
| same port and device id in two backends, one rule each; edit, save | one row; one rule is moved to the other backend's device | two rows; untouched | as in the first run |
| untick "Read-only", save | `read-only=True` stays | option removed | as in the first run |
| rule made with `qvm-device --ro`, opened for editing | shown unticked | shown ticked, still read-only after an edit | as in the first run |
| two devices with the same device id | one missing from the list, edit of the other fails | both listed, edit saved | as in the first run |
| double-click a dom0 rule | edit dialog opens | nothing opens | as in the first run |
| remove a rule and re-add it for the same device and qube | "already assigned" error | saved | as in the first run |

Adding, editing and removing an ordinary rule gives the same result in all three runs. Unit tests: 355 passed on `main`, 356 with the whole series of eleven commits (one test belongs to another record); the five regression tests written for these cases fail on `main` and pass with the commits. The prepared fix for qubes-issues#10896, a different bug in the same file, applies before or after these commits without conflicts.

Full record with logs, screenshots, scripts and patches: [README.md](README.md)
