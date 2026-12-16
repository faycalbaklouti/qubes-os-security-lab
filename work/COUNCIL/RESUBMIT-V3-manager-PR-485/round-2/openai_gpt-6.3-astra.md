BLOCKING: none

NON-BLOCKING:
- Smallest fix | Remove the finished thread before opening its message box in both windows; the production diff does only that.
- State ownership | `VmManagerWindow.clear_threads()` selects the finished thread at `qubesmanager/qube_manager.py:1261-1262` and removes it at `:1269`. `VMSettingsWindow.clear_threads()` does the same for its own list at `qubesmanager/settings.py:334-335,342`. Neither adds a scan or schedules another callback.
- Existing code | I searched `qubesmanager/` for `threads_list`, `clear_threads`, `isFinished`, thread helpers and fixtures. Both methods reuse their existing `remove()`. No shared cleanup helper exists. The tests reuse `qubes_manager` and `settings_fixture`; `test_320_clear_threads` covers sequential completion only.
- Deletions | None. The callbacks at `qubesmanager/tests/test_qube_manager.py:1142-1146` and `qubesmanager/tests/test_vm_settings.py:839-843` simulate one nested completion each. Both tests check that each warning appears once, in order, and both threads leave the list. Neither tests only a guard. The recorded revert run failed both new tests.
- Scope | No operators, defaults, message selection, progress handling, Settings close behavior or existing tests changed. All four file diffs match tree `8c730e3f8af4bee4dfa0c0834a099cf25fc90270`. The recorded suite passed 424 tests with one skip.

CHOICE: n/a

VERDICT: ship
