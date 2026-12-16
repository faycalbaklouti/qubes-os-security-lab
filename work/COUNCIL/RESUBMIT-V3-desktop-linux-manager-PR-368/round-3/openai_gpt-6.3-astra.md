BLOCKING: none

NON-BLOCKING:
- The smallest fix is to refresh the pane from the selected model row whenever the selection changes. | The production diff does only that.
- `Gtk.TreeSelection` owns the selection. `qui/updater/progress_page.py:110` connects the signal, `:344-348` resolves the row once, and `:350-352` selects the activated path. The summary callback at `:326-329` uses the same path. | Keep the explicit reset at `:334-338`: the initial display needs the empty-pane state even when nothing was selected.
- I searched `qui/updater/` for `get_selected`, `select_path`, `set_active_row`, column constants and page fixtures. `utils.py:245` stores the row in column zero. `ListWrapper.get_selected()` at `utils.py:339-350` collects checked qubes instead. | Keep `QubeUpdateDetails.set_active_row()` at `progress_page.py:441` as the sole renderer. The existing `real_builder` and `updateable_vms_list` fixtures supply the widgets and qubes; the latter uses a mock store that cannot exercise GTK sorting.
- Both tests at `qui/updater/tests/test_progress_page.py:338-356` exercise behaviour. Clearing the selection must clear the pane. The assertion at `:353` establishes that sorting actually changed the first row, so the old positional lookup cannot pass accidentally. | Delete neither test, the shared fixture nor the empty-selection branch. No test exercises only a guard.
- No unrelated operators, defaults or existing tests change. The plan's keyboard rationale is unproven: `qui/updater.glade:314` sets `can-focus` to false. | Drop the keyboard claim from the rationale. Keeping the existing activation connection preserves its behaviour without duplicating the lookup.

CHOICE: n/a

VERDICT: ship
