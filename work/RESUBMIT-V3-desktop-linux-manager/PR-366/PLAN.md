# PR 366 plan: the devices menu reads device names from a qube as markup

Item RESUBMIT-V3-desktop-linux-manager-PR-366, QubesOS/qubes-desktop-linux-manager#366, fixes QubesOS/qubes-issues#11384. Plan, code and commit messages by Claude Opus 5.5. The PR head's commit has no recorded author model, so every line is written again in this lane with the same behaviour.

## Problem
The devices tray menu passes device names, which the qube that provides the device sets, to `Gtk.Label.set_markup()`. A name with tags changes how dom0's menu looks, and a name with a bare `&` (the real usb.ids name "Wireless Mouse & Keyboard") leaves the label empty.

## Owner note (C1.2)
1. Owner: the three widgets in `qui/devices/actionable_widgets.py` that build markup from device data: `MainDeviceWidget` (the row), `DeviceHeaderWidget` (submenu header and its parent line) and `DetachWithWidget` (the "Detach from ... with" row).
2. Existing helper: `GLib.markup_escape_text()`, which the guide names for any string a qube controls (used the same way in `qui/utils.py` and `policy_editor.py`).
3. Siblings: every other `set_markup()` in `qui/devices/` takes constant text or validated qube names; none takes device data.
4. Places this patch will change: the four expressions where device data enters markup.

## Options
A. Escape the device data where it enters markup (+9 -4 in one file); the widgets' own markup (bold, the blue NEW marker) stays.
B. Switch the labels to `set_text()`. Loses the NEW marker and the bold detach text, so it changes the look.
C. Escape once in `backend.Device.name`. Every other user of `name` (sorting, notifications that use plain text) would get escaped entities.

Recommendation: A, which is also the PR head's production code. The guide prefers `GLib.markup_escape_text` at the point of use.

## Commits
1. `qui-devices: escape device names before Pango markup` with `Fixes QubesOS/qubes-issues#11384`.
2. `qui-devices: test device names with markup characters`: one test in the existing `qui/tests/test_device_input_warning.py` using its `make_device` helper (gains a `description` argument) instead of the PR head's new `MagicMock` helper; checks the row, the header, the parent line and the detach row show the text.
Tree: same as the earlier shape-reviewed tree f3968f9a (RCODE-dlm-366 round 6), so the live proof `proofs/QubesOS__qubes-desktop-linux-manager__366-r2` holds. Shortstat vs main: head +56 -4, revision +34 -7.

## Text plan
Visible: what breaks (a markup name restyles the menu, a `&` empties it), who sets the name, the fix. Bold Testing fold: nested Qubes OS 4.3.2, official vs change vs official again, normal rows unchanged, not covered (parent line not reachable live, no physical device), screenshots of the menu before and after, proof link. Title unchanged plus `[bug:low]`. No reply: marmarta asked on 11 Dec for real-system tests and screenshots; our 12 Dec comment and this body's screenshots answer it, and she asked for no code change.

## Choice
A, two commits.

Round 1 (GPT 6.3 Astra) agreed with option A; its points on the text plan and the evidence are answered in round-1/RESPONSES.md and applied to FACTS.md.
