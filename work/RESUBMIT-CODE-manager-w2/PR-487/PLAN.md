# Plan: revision of QubesOS/qubes-manager#487 (PCI "no strict reset" option in Qube Settings)

## Problem

In Qube Settings, Devices, "Configure strict reset for PCI devices" opens a dialog that never shows a device as selected, even when its assignment has `no-strict-reset` set (marmarek's QubesOS/qubes-issues#5554), and unselecting a device there changes nothing. So the option can be turned on in this window but not off again. The open PR fixes it but also copies qubesd's boolean rule into the GUI and carries a second test and a helper for that.

## Options

A. Keep the PR as it is: port id fix, remove the key instead of storing `False`, record the applied state after Apply, and read stored values with qubesd's `1/yes/true/on` rule; two tests and a shared helper (settings.py +10/-7, tests +77).

B. Shrink it: the port id fix, removing the key, recording the applied state; drop the read-side rule, the test of it and the helper; one test in the existing device tests (settings.py about +7/-6, tests about +45).

C. Port id fix only, with one test of the initial state (settings.py +1/-3).

D. As B, but after Apply read the option back from qubesd (`define_strict_reset_devices()` again) instead of recording what was applied.

## Trade-offs

- A fixes the most edge cases, but the rule it copies belongs to qubesd (`templates/libvirt/devices/pci.xml`), so the GUI would have a second place deciding what "on" means. It only matters for a `False` written by another tool, and for that value it shows "off" while qubesd 4.3.53 (in the 4.3 `current` repository today) has the option on.
- C is the smallest, but the port id fix makes unselecting reachable for the first time, and it would store `False`: this window reads that back as on (any non-empty string), and qubesd before 4.3.54 applies it. The fix would then show the option, let the user unselect it, and show it again.
- B removes the key the way the new-assignment branch in the same function already writes it (only `True`, never `False`), so absent means off on every qubesd version, and the window's own round trip works without any parsing. The recorded state needs one line; without it "select, Apply, unselect, Apply" in one window leaves the option on, on `main` too.
- D avoids keeping state but adds an Admin API call per Apply and needs `define_strict_reset_devices()` to clear its list first.

## What the maintainers would prefer

B. Evidence:
- The repository guide (references/repos/qubes-manager.md): "Prefer cached state to extra Admin API calls" (qubes-manager#408), smaller designs ("Do we actually need it?", qubes-manager#467), existing parameters over new functions (qubes-manager#443). That rules out D and the extra rule in A.
- The code's own convention: `__apply_devices_tab__()` builds new assignments with `options = {}` and adds `options["no-strict-reset"] = True` only when it is on (settings.py on `main`, lines 1639-1641). Removing the key on "off" follows it.
- marmarek's issue asks for the dialog to show what is set; B shows it and keeps changes made there, nothing else.

## What the revision changes

`define_strict_reset_devices()`: append `assignment.port_id` as it is. `__apply_devices_tab__()`: when the option is off, `pop` the key instead of storing `False`; after the loop over devices, set `current_strict_reset_list` to a copy of `new_strict_reset_list`. One test, `test_605_device_no_strict_reset`, in `qubesmanager/tests/test_vm_settings.py` with the `test-pci-dev` fixture: the device with the option is shown as selected, unselecting it reassigns without the option, selecting it again in the same window reassigns with it. One commit, message rewritten from the final diff.

## Verification

The repository's CI commands in a Fedora 44 container (as GitLab CI: `make ui res`, `xvfb-run ./run-tests.sh`, pylint), the new test in three arms (fails on `main`, passes with the change, fails with the change reverted), style-check shape and commit-msg, and the live run again on Qubes OS 4.3.2: official package, package with the change, official package again, with the proof's three cases and its must-keep-working list.

## Choice (after plan round 1)

A, with the tests revised; not B. The deciding evidence is the maintainers' own rule for the option: qubesd reads it as on only for `1`, `yes`, `true` or `on` since QubesOS/qubes-core-admin 2ae2cf76 (merged into `main` and `release4.3` 4.3.54), and marmarek asked in QubesOS/qubes-issues#5554 that "Same devices are selected for `no-strict-reset`". Salt (`pci_strictreset: true`) and `qvm-device -o no-strict-reset=False` store `False`; B would show such a device as selected on the target branch, where `main` shows it unselected. A doesn't add a second place: it replaces the truthiness test in the same line. `qubesadmin.utils.qbool` isn't used because it raises on values qubesd takes as off and isn't in `release4.3`. D is rejected on size (it also needs `define_strict_reset_devices()` to clear its list).

## Choice amended after patch round 3

A, with the stored choice kept per device instead of per port. In round 3 GPT 6.3 Astra reproduced that with the port id kept as qubesd sends it, a device that replaces another at the same port gets the other device's "no strict reset" choice, which `main` doesn't do (only because of the `:` bug). The tab already compares devices when it removes assignments (`ass.device not in new_devs`), and qubesadmin compares devices by port and device id, so the fix keeps `assignment.device` in the lists and compares devices in the dialog and in Apply: 3 more changed lines in `settings.py`, 3 in `device_list.py`. It also gives two assignments at one port separate choices (round 2's points). A test for the replacement case is added (`test_607`).

The text below describes the choice after round 1. So `settings.py` stays as on the PR head. The tests change: the mocked assignment follows qubesd after the first Apply (the reselect line was untested, shown by mutation), and the `False` test asserts the dialog instead of an internal list. The commit message is written again from the final diff. Answers to every critic point: COUNCIL/RESUBMIT-CODE-manager-w2-487/round-1/RESPONSES.md.
