1. The smallest fix is to move the existing `self.threads_list.remove(thread)` above the message box in `clear_threads()`, so a nested call made while the box is open no longer finds the same finished thread. The diff does only that, once in each of the two copies. It also adds one 2-line comment per copy and one test per copy.

2. `clear_threads()` owns the state in each window: `VmManagerWindow.clear_threads` (`qubesmanager/qube_manager.py:1260`) and `VMSettingsWindow.clear_threads` (`qubesmanager/settings.py:333`). It is the only place that takes entries out of `threads_list`. The diff changes the order of that one removal in each copy: `qube_manager.py:1267-1269` (old line 1280 removed) and `settings.py:340-342` (old line 345 removed). `self.threads_list.remove(thread)` is in 2 places on base and 2 on head. Nothing else in the diff computes, filters or schedules thread cleanup. The `append`/`finished.connect` sites (`qube_manager.py:1668-1951`, `settings.py:939-1779`) are not touched.

3. No helper does any part of this. What I searched:
   - `threads_list` and `clear_threads` across `qubesmanager/`: only the two windows have them.
   - `qubesmanager/common_threads.py`: `QubesThread` only carries `msg` and `msg_is_success`; `busy_cursor` is unrelated.
   - The guide's Reuse list in `utils.py` (`handle_exception`, `run_asynchronous`, `run_synchronous` and the others): none manages a thread list.
   - Test fixtures: the new tests use the existing `qubes_manager` fixture (`test_qube_manager.py:45`) and `settings_fixture` (`test_vm_settings.py:81`, parametrized with `"test-vm-set"` like its neighbours). The thread mocks copy the `mock.Mock(spec=[...], **{'isFinished.return_value': ...})` shape of `test_320_clear_threads` (`test_qube_manager.py:1083`). There is no shared thread-mock helper to reuse, and the guide shows pylint's `duplicate-code` is disabled.

4. I would delete nothing.
   - `test_321_clear_threads_nested` (`test_qube_manager.py:1129-1153`) and `test_114_clear_threads_nested` (`test_vm_settings.py:832-859`) each make the reported nested call through the `QMessageBox.warning` side effect. Each one fails on base with the `ValueError` and covers a separate copy of the code, so neither is redundant.
   - The `if mock_warning.call_count == 1` check in each test is needed. Without it, the second message box would call `clear_threads()` again on an empty list and raise `RuntimeError`.
   - Neither test exercises a guard; both assert what the user sees (both messages shown, in order) and the final list state.

5. No operator, default, wording, existing test or public API changes. The only behaviour change is the intended one: in the nested case the second message now shows and the window keeps running, where before it aborted. `test_320_clear_threads` is unchanged, and CI (pipeline 3191005185) reports it passing.

BLOCKING: none

NON-BLOCKING:
- The 2-line comment above each moved `remove()` (`qube_manager.py:1267-1268`, `settings.py:340-341`) | Optional removal. The new tests already lock the order and the file has few comments. It says why, so C2.4 allows it.
- The commit message sentence flagged by S6 ("QMessageBox runs a nested event loop, so when another thread finished...") | Prose only, not code. Leave the commit as is, as DECISION.md argues; the PR body can split the chain.

CHOICE: n/a

VERDICT: ship
