1. The smallest change that fixes the symptom is assigning `self.choice_allow_usb_keyboard.get_selected()` to `self.qubes_data.allow_usb_keyboard` inside `QubesOsSpoke.apply()` in `org_qubes_os_initial_setup/gui/spokes/qubes_os.py`. Yes, the diff does only that, wrapped across three lines to stay within the repository's 88-column Black limit (90 characters on one line, matching `disp_firewallvm_and_usbvm` at lines 746-748 of the same method).

2. `QubesInitialSetup` (`org_qubes_os_initial_setup/service/qubes.py:72,116,137-147`) owns the `allow_usb_keyboard` option state, exposed over D-Bus by `QubesInitialSetupInterface.AllowUsbKeyboard` (`service/qubes_interface.py:169-175`), serialized via `QubesData.bool_options` (`service/kickstart.py:48`), and applied in `ConfigureDefaultQubesTask.run()` (`service/tasks.py:262-263`); on the GUI side, `QubesOsSpoke.apply()` (`gui/spokes/qubes_os.py:722-778`) owns copying widget selections back to `self.qubes_data`. The diff touches only one place, `org_qubes_os_initial_setup/gui/spokes/qubes_os.py:757-759`, with no duplicate computation, filtering, or scheduling.

3. Searched the full tree at `/srv/lanes/RESUBMIT-CODE-anaconda-addon/lane/PR-30/arms/head` (all 15 Python files, `qubes_os.glade`, `.gitlab-ci.yml`, `qubes-anaconda-addon.spec.in`, `.qubesbuilder`, `Makefile.builder`) for `allow_usb_keyboard`, `allow_usb_mouse`, `usb_keyboard`, `bool_options`, and `qubes_data.`. The diff already reuses the existing `QubesChoiceBase.get_selected()` helper (`gui/spokes/qubes_os.py:80-85`) and `CamelCaseWrap` / `to_camel_case` (`utils.py:249-263`) over `QUBES_INITIAL_SETUP` (`constants.py:29-31`). `QubesData.bool_options` (`service/kickstart.py:36-50`) is looped in `service/qubes.py:181,198` and `tui/spokes/qubes_os.py:87,207`, but GUI widget attribute names do not match property names uniformly, so `gui/spokes/qubes_os.py` assigns each widget explicitly in `refresh()` and `apply()`. No test suite or test fixtures exist in the repository.

4. None. The single hunk adds one statement with no new branches, helpers, or tests, so there are no hunks, branches, or guard-only tests to delete.

5. No operators, defaults, packaging files, or existing tests change. One consistent side effect of using `QubesChoiceBase.get_selected()` is that when `choice_usb` is unselected or disabled (booted from USB disk) or `check_advanced` is ticked, `choice_allow_usb_keyboard` is insensitive and `apply()` now saves `allow_usb_keyboard` as `False` instead of leaving a detected `True` behind, matching sibling dependent options `usbvm_with_netvm` and `allow_usb_mouse` (lines 755-756).

BLOCKING: none
NON-BLOCKING: none
CHOICE: n/a
VERDICT: ship
