# FACTS for the revision of QubesOS/qubes-desktop-linux-manager#366 (D1 fact list)

For the prose step, which writes the PR body again from this list and the final diff (D2.9). Placement: V visible, F fold, P proof folder, X drop. Every number below is on the proof page or in the diff.

Title (unchanged): `qui-devices: escape device names before Pango markup [bug:low]`. The commit subject without the tag; `bug:low` as now (issue `P: minor`); the priority judge may change it.

## Symptom (V)

- The devices tray menu reads a device's name as Pango markup. A name with a bare `&` comes out empty: with the official 4.3.26 package, the row and the submenu header of a device that dom0 names `Mouse: CHERRY Wireless Mouse & Keyboard` (the real usb.ids entry for 046a:002a) showed no text, and the widget logged `Failed to set text 'Mouse: CHERRY Wireless Mouse & Keyboard ...' from markup due to error parsing markup`.
- A qube that provides a device can also change how its name looks: a USB device named `<span foreground="red" size="xx-large"><b>FAKE DOM0</b></span>` showed large red text in the menu row, the submenu header and the microphone's "Detach from test-usb with ..." row.

## Who and when (V, one clause)

- Any device whose name contains `&`, `<` or `>`. Names come from dom0's usb.ids when the IDs are known (90 vendor and 84 product names there contain `&`) and otherwise from the device's own strings, which the qube that provides the device controls. (P: the counts; X in visible text.)
- No user report found (qubes-issues searched for "ampersand device" and "Failed to set text"). The issue is QubesOS/qubes-issues#11384 (ours, `P: minor`).

## Cause (V, one sentence)

- Three widgets pass a device's name (and the parent device's id, and the names of devices linked to the microphone) to `Gtk.Label.set_markup()` as they are.

## The change (V, behaviour terms)

- Escape those values with `GLib.markup_escape_text()` where each markup string is built. The widget's own markup stays: the bold text and the blue NEW marker still render.

## Why this design (F or one V clause if asked)

- Escaping where the markup is built keeps the device's name plain text in the backend, where it is also used for sorting. It is the repository's helper for qube-controlled text (`new_qube_app.py`), and the same kind of change as DemiMarie's #236 in this file, which marmarta called "otherwise looks fine".
- The production lines are the same as in the PR's first version; this revision rewrites the test (it reuses the module's `make_device()` instead of a new mock helper and checks four labels with three different names: the device and the parent with tags and a bare `&`, the companion with tags only) and the commit message.

## Verification (V: one or two sentences; F: traces)

- Live on Qubes OS 4.3.2 (R4.3, Xen 4.19.6), with the official 4.3.26 RPM, 4.3.26 plus this change (same hunks; a dom0 package built from `main` doesn't install on 4.3), and the official RPM again: before/after as above, with a full-screen screenshot pair of the menu (`366-official-menu.png`, `366-patched-menu.png`) and the reverted run identical to the first (`366-official-again-menu.png`). With the patched package the widget logged no `Failed to set text` line (run 3), and an ordinary block device's row and attach submenu look the same. Test devices were published by root in a throwaway qube into its QubesDB, where a USB qube publishes its devices; dom0's `qvm-device usb list` showed the names.
- Unit test `test_device_names_are_shown_as_text` fails on `main` (the label is empty, GTK's markup error), passes with the change, fails again with it reverted. CI as the repository runs it, on the final tree f3968f9a: 447 passed, 1 skipped (446 on `main`), pylint 10.00/10, mypy and black clean, the screenshot job passes.
- F: the three-arm output, the CI summary, the live log of run 2 (official, patched, official again) and run 3 (patched), each in its own `<details>`.

## Limits (V: at most one sentence; rest P)

- V candidate: the parent line was not shown live, because the current dom0 rejects markup characters in a parent device id before it reaches the GUI (QubesDB path check), so that escape is defensive.
- P: the patched submenu headers of the two USB devices were not captured in this run (the 12 Dec screenshot `366-bpdlm366-submenu.png` shows the header with the same code); no physical USB device was used (the name reaches dom0 the same way); nested lab, dom0 KSM off, KSM on the KVM host underneath (no effect on rendering).

## References (V trailer)

- `Fixes QubesOS/qubes-issues#11384` (in the PR text, the exact form).
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e9827506426a759c31e13dc1a6404ad158db5239/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/README.md (README of `proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r2/`).
- Models line (from the records, see SUMMARY.md): `Models used: finding by <unknown, attribution record>, verification by Claude Opus 5.5, patch by Claude Opus 5.5 (production lines unchanged from the first version, whose author model is not on record), review by <council critics of the last rounds>, text by <prose step model>.` then `Written with AI assistance.`

## Leave out (X)

- The attribution history, the retyping, lab and host names, lane names, the fork incident, the QubesDB and usb-proxy observations about other components, the council.
