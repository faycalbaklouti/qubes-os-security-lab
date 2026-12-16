# QubesOS/qubes-desktop-linux-manager#366: facts for the text

Written by Claude Opus 5.5 from the final branch (commits efcd605 fix, 720995f test; tree f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4) and the proof pages. One fact per line; the prose step decides what is visible.

1. Symptom: the devices tray menu reads device names as Pango markup. Tags in a name change how dom0's menu looks (a name can show "FAKE DOM0" in large red letters), and a bare `&` leaves the label empty. A real device does that: the usb.ids name of 046a:002a is "Mouse: CHERRY Wireless Mouse & Keyboard", and its row and submenu header are empty.
2. Who sets the name: the qube that provides the device (sys-usb for USB devices) publishes it; dom0's menu shows it in the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row of a linked device.
3. Cause: those four places pass device data to `set_markup()` without escaping.
4. Change: escape the device data with `GLib.markup_escape_text()` where it enters the markup. The widget's own markup (bold detach text, the blue NEW marker) stays.
5. Why this design: escaping at the point of use keeps the widgets' formatting; switching the labels to plain text would lose it, and escaping in the device object would put entities into every other use of the name.
6. Verification, live: Qubes OS 4.3.2 in a virtual machine (KSM details on the proof page). A dom0 package built from `main` doesn't install on 4.3, so the change was backported onto `v4.3.26` and built as an RPM from the repository's spec file. Root in a throwaway qube wrote two USB devices into the qube's own QubesDB, where a USB qube publishes its devices; no physical device. The test ran the released package, the patched one and the released one again, restarted the devices widget, opened the tray menu with `xdotool` and captured the whole dom0 screen.
   - Released 4.3.26: the CHERRY row and its submenu header are empty, and the widget logs `Failed to set text 'Mouse: CHERRY Wireless Mouse & Keyboard' from markup due to error parsing markup: Error on line 1: Entity did not end with a semicolon`; the markup name shows "FAKE DOM0" in large red letters in the row, the submenu header and the microphone's "Detach from test-usb with ..." row.
   - Patched: both names are shown as text, followed by the NEW marker; no `Failed to set text` line.
   - Regression: an ordinary block device's row, the microphone and the attach submenu look the same with both packages.
   - Screenshots (full dom0 screen): `366-official-menu.png` (released), `366-patched-menu.png` (patched).
7. Verification, unit and CI (this lane, Fedora 41 image with the commands of `.gitlab-ci.yml`): the fix commit alone passes the existing suite (446 passed, 1 skipped); with the test commit 447 passed, 1 skipped; pylint 10.00/10, mypy and black clean on both. The new test fails on `main`'s code (GTK can't parse the name and leaves the label empty), passes on the branch and fails with the fix commit reverted.
8. Not covered live: the "This device is a child of ..." line (dom0 rejects a parent id with markup characters before it reaches the menu, so only the unit test covers that escape); a physical device with such a name.
9. Proof page: PROOF_URL (this lane's page; it links the full live run in `proofs/QubesOS__qubes-desktop-linux-manager__366-r2`).
10. References: `Fixes QubesOS/qubes-issues#11384`.
11. Disclosure sentence: added by the lane at assembly.
