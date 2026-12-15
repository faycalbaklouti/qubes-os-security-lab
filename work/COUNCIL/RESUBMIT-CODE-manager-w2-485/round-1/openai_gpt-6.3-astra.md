BLOCKING: none

NON-BLOCKING:
- The smallest fix is to remove each finished thread before showing its message, so a nested call cannot select it again. The production diff does only that. | Keep both moves.
- `VmManagerWindow.clear_threads()` owns its list at `qubesmanager/qube_manager.py:1260-1269`; `VMSettingsWindow.clear_threads()` owns its separate list at `qubesmanager/settings.py:333-342`. Both retain the existing `isFinished()` filter. | Keep both owners. The [earlier merged fix](https://github.com/QubesOS/qubes-manager/commit/22a9823871a8ea17880a584a83be57e44da05bb6) also changed both handlers.
- Searched for `threads_list`, `clear_threads`, `isFinished`, and `finished.connect` across the repository. Neither `utils.py` nor `common_threads.QubesThread` provides shared cleanup. The existing `qubes_manager` and `settings_fixture` fixtures supply the windows. | Reuse those fixtures as written.
- The callbacks at `qubesmanager/tests/test_qube_manager.py:1142-1146` and `qubesmanager/tests/test_vm_settings.py:839-843` simulate the same nested completion in separate windows. Both tests check that each warning appears once and both threads are removed. The existing `test_320_clear_threads` never re-enters the handler. | Delete neither test. Neither exercises only a guard.
- No operators, defaults, message selection, progress handling, Settings close condition, or existing tests change beyond the cleanup order. | No further cuts on tree `8c730e3f8af4bee4dfa0c0834a099cf25fc90270`.

CHOICE: n/a

VERDICT: ship
