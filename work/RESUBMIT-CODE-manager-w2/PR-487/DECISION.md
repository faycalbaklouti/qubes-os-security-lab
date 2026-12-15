# PR 487: revise the code (choice kept per device), the tests and the commit message

QubesOS/qubes-manager#487, "settings: show and clear the PCI no-strict-reset option [bug:low]"
Current head 54f38f00efae626371c39906ca128df7223b0935, tree 262ec9fa57727fe558322bf978fa01717708c048, parent = `main` 55a87fe7ae5d (unchanged since 8 Dec).
Revision: commit ee251b691b84c19c59c7898e1ba512226c352c61, tree fa54bf8d4e0fed507bda2c6a73bc41e9baa63f27, parent `main` 55a87fe7ae5d.
Decided by Claude Opus 5.5 as code author on 15 Dec 2026 (writer gate: Opus 5.5 while Fable 5.2 access is constrained). The PR's code was written by Claude Opus 5.5 (lane EXP-U14-VER-R2, attribution record RESUBMIT-ATTRIB); the finding came from a Gemini 4 Carbon audit lane and matches marmarek's report. The revision is written by Claude Opus 5.5 in this lane.

## State of the PR (read 15 Dec 11:20 UTC, again 14:15 UTC)

- No review and no comment by a person (only Codecov). No reply is owed.
- CI on the merge with `main` (GitLab pipeline 3194388690): all 26 jobs passed; `checks:tests` 424 passed, 1 skipped; `checks:pylint` 10.00/10.
- QubesOS/qubes-issues#5554 was filed by marmarek (R4.0, 3 Jan 2020): the initial state of the option "is always clear, even if it set for some devices"; expected: "Same devices are selected for `no-strict-reset`." The end-of-life bot closed it as not planned in Aug 2023. The bug is still there on 4.3.2 and on `main`. No other PR for it.

## Owner note (C1.2)

1. Owner: the devices tab of `VMSettingsWindow` keeps the window's record of which assigned PCI devices have `no-strict-reset`: `define_strict_reset_devices()` fills `current_strict_reset_list` (what qubesd has) and `new_strict_reset_list` (what the user wants), `PCIDeviceListWindow` edits the second one in place, and `__apply_devices_tab__()` writes the difference to qubesd.
2. Existing helpers: qubesd stores the option per assignment, and qubesadmin compares devices by port and device id (`VirtualDevice.__eq__`); `DeviceAssignment.device` gives the device an assignment refers to, also for a wildcard assignment (`device_id='*'`, which this window creates) and for a device that is gone (`UnknownDevice`). The tab already uses both: rows of lost devices are `ass.device`, and Apply removes assignments with `ass.device not in new_devs`. qubesd's rule for the option is `1`, `yes`, `true` or `on` (any case) means on (`templates/libvirt/devices/pci.xml:2`, QubesOS/qubes-core-admin 2ae2cf76 in `main` and `release4.3` 4.3.54). The new-assignment branch writes only `True` or nothing.
3. Siblings: every row of the tab carries its device (`DevListWidgetItem.dev`); only the strict-reset record used port ids, and `define_strict_reset_devices()` converted them to the `00:1f.3` form.
4. Places the patch changes: `define_strict_reset_devices()` (keep the device of each assignment; read the value as qubesd does), `__apply_devices_tab__()` (compare devices; remove the option instead of storing `False`; record the applied state), `PCIDeviceListWindow.fill_device_list()` (map each row to its device), three tests next to the device tests.

Duplication count (C3.7): the test for "the option is on": 1 place on base, 1 on head (same line). The identity of a stored choice: on base port ids in three places with two forms (`00:1f.3` in `define_strict_reset_devices()`, `00_1f.3` in the dialog and Apply); on head the device in the same three places, one form. `PCIDeviceListWindow` construction in the tests: 1 helper, 4 calls; the reopened window with an `Assigned` reply: 1 helper, 3 callers.

## Why this change

Each part fixes a failure a user meets, and each fails a test when it is undone on its own (`logs/unit-487-candC.log`):
- The device kept instead of a converted port id: with `:` the stored ids never match, so the dialog starts empty and leaving a device unselected looks like no change (marmarek's report). Keeping the port id as qubesd sends it, as the PR's first commit does, is not enough: then the choice belongs to the port, and a device that replaces another at the same port silently gets the other device's "no strict reset" (reproduced by GPT 6.3 Astra in patch round 3, `logs/exp-replace.log`). Comparing devices, as the tab already does when it removes assignments, keeps the choice with the assignment it was set on, as qubesd stores it.
- Value read with qubesd's rule: Salt `pci_strictreset: true` (qubes-mgmt-salt-dom0-qvm `_modules/ext_module_qvm.py:971`) and `qvm-device -o no-strict-reset=False` store `False`. qubesd 4.3.54 and later reads it as off; plain truthiness would show it as selected.
- Option removed instead of storing `False`: the window then writes only `True` or nothing, as its new-assignment branch does, and older qubesd (4.3.53, in the 4.3 `current` repository today) would read a stored `False` as on.
- Applied state recorded after Apply: `apply()` rebuilds only the basic and advanced tabs, so without it "select, Apply, unselect, Apply" in one window leaves the option on.

Not used: `qubesadmin.utils.qbool` (raises on values qubesd takes as off, and isn't in `release4.3`'s qubesadmin). Rejected: reading the option back from qubesd after Apply (an extra Admin API call per Apply, and the list would need clearing); the port id fix alone (the replacement case above).

Considered: `DeviceAssignment.device` raises `ProtocolError` when an assignment without a port matches several devices. `__apply_devices_tab__()` on `main` already calls it for every assignment, so the change adds no new failure; it calls it once more, at window open, only for assignments with the option set.

## Tests (C4.3, C4.5)

- `test_605`: shows a device with the option as selected; unselecting it and Apply sends the assignment without the option; selecting it again in the same window and Apply sends it with the option. The mocked `Assigned` reply follows qubesd after the first Apply, and the second phase starts with `actual_calls.clear()` (as the retry test at line 331 does), so it shows that the option is sent again and the plain assignment is not.
- `test_606`: a stored `False` shows the device listed and not selected.
- `test_607`: only the lost device's assignment has the option; replacing it with the device now at that port shows the new device unselected, and Apply assigns it without the option.
- Arms: `main` with the tests: `test_605` fails, the other two pass (`main` hides the option); the revision: all pass; each part undone: the matching test fails (`m1`, `no-pop`, `no-record`: `test_605`; `no-readrule`: `test_606`; `by-port`: `test_607`; a dialog that lists nothing: `test_605` and `test_606`).

## Commit message

Written again from the final diff, with the wording points of patch rounds 2 and 3 (style-check: 0 warnings).

## Size

`git diff --shortstat` against `main`: PR head 2 files changed, 87 insertions(+), 7 deletions(-); this revision 3 files changed, 147 insertions(+), 13 deletions(-) (`SHORTSTAT.txt`). Non-test code: `settings.py` +13/-10 (head +10/-7), `device_list.py` +3/-3 (new). No maintainer comment asked about size. The non-test growth is the per-device identity (6 changed lines), the fix for a regression the head would introduce; the test growth is `test_607` and the two checks a critic asked for in `test_605`. style-check shape: 29 changed non-test code lines (below 30), test-ratio WARN (81 test code lines for 13 non-test lines): three tests for the three behaviours the commit message names, each failing with its own mutant.

## Verification on the revision

- CI jobs as `.gitlab-ci.yml` runs them, Fedora 44 container: pylint 10.00/10; `run-tests.sh` 425 passed, 1 skipped; `checks:screenshots` the same on `main` and on the revision (skipped in both).
- The commit cherry-picks cleanly onto `release4.3` 15f8d8e and onto the tag `v4.3.25-1`, with the same patch id as on `main` (`logs/rpm-build-487c.log`, `logs/patch-id-tag-vs-main.txt`).
- Live: four arms on Qubes OS 4.3.2 (official package, the PR's current head, this revision, official again), each with the cases of the first proof plus the replacement case; see `live/` and SUMMARY.md.

## Records

PLAN.md (with the choice and its amendment after round 3), COUNCIL/RESUBMIT-CODE-manager-w2-487 (plan round 1, patch rounds 2 to 4 and their RESPONSES.md, then the shape round), SHORTSTAT.txt, TREE.txt, TRACKER-NOTE-pci-strict-reset-port-identity.md (now fixed by this revision).
