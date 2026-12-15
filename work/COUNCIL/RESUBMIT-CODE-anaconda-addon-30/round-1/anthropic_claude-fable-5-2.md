1. The smallest fix is one assignment in `QubesOsSpoke.apply()` that copies `choice_allow_usb_keyboard.get_selected()` into `qubes_data.allow_usb_keyboard`, the same way `allow_usb_mouse` is copied on the line above it. The diff does only that: one file, three added lines, `org_qubes_os_initial_setup/gui/spokes/qubes_os.py:757-759`, and nothing else differs between the base and head trees (`diff -r base head`).

2. The state belongs to the service: the `QubesInitialSetup._allow_usb_keyboard` default at `service/qubes.py:116`, the D-Bus property in `service/qubes_interface.py:170-175`, and the use in `ConfigureDefaultQubesTask.run()`, which schedules `pillar.qvm.usb-keyboard` (`service/tasks.py:262-263`). The diff computes nothing itself. It writes the GUI value into that one place, and `refresh()` at `gui/spokes/qubes_os.py:695` already reads it back. No second place computes, filters or schedules the same thing. The text-mode spoke already writes the field through its loop over `bool_options` (`tui/spokes/qubes_os.py:207-208`), and kickstart carries it through `bool_options` (`service/kickstart.py:48`, `service/qubes.py:181-183`).

3. The diff already reuses `QubesChoiceBase.get_selected()`. It returns false when the checkbox is insensitive, so the dependency on `choice_usb` and the "advanced" switch still apply. It also reuses `CamelCaseWrap`, the same setter path the mouse line uses. I searched the head tree for `allow_usb_keyboard|AllowUsbKeyboard|usb_keyboard|allow_usb_mouse` and got 48 hits in 7 files. There's no other helper and no test fixture; the repository has no tests.

4. I would delete nothing. The hunk is the whole fix. Black's default 88 columns forces the wrap in parentheses, because the one-line form is 90 characters (the standing format, commit `2fca233` "Apply python-black"). There are no tests in the diff or in the repository, so no test exercises a guard instead of a behaviour.

5. The patch changes no operators, no defaults and no existing tests. The visible behaviour now follows the checkbox, and that is the bug. One side effect follows from `get_selected()`: if sys-usb is unticked or "Do not configure anything" is ticked while a USB keyboard was detected, the value is now False. Before, it kept the detected default of True (`service/qubes.py:116`). In the first case the pillar was enabled with no sys-usb. The new behaviour matches the mouse option and is correct. It still goes beyond the reported symptom.

BLOCKING: none

NON-BLOCKING:
- The value is now also False when the checkbox is insensitive (sys-usb unticked or "advanced" ticked). Before, the detected default of True went through to `pillar.qvm.usb-keyboard`. | No code change. Mention it in one sentence of the PR text if a maintainer asks, because it is a second visible effect of the same line.
- The text-mode spoke still has no keyboard checkbox, so it always keeps the detected default (`tui/spokes/qubes_os.py:188-193` has only the mouse box). | Out of scope here. Keep it as a separate follow-up, not in this PR.
- The subject is 44 characters. The repository's p90 since 2024-12 is 42 (`qubes-anaconda-addon.md` section 5). | Information only. The trailer form `Fixes QubesOS/qubes-issues#11408` matches the commits that already use it.

CHOICE: n/a

VERDICT: ship
