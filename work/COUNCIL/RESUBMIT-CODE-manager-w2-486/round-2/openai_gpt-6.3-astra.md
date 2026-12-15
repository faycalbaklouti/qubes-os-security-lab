BLOCKING: none

NON-BLOCKING:
- `qubesmanager/clone_vm.py:83` | Adding `.` to the character class fixes editing a dotted clone suggestion. The diff also fixes the same omission in search. Keep both, following [Marta’s merged underscore fix](https://github.com/QubesOS/qubes-manager/commit/3f0af4498c17bbabcae64e837e1313c8c4fc001b).
- `qubesmanager/clone_vm.py:81-85` and `qubesmanager/qube_manager.py:865-870` | `CloneVMDlg.__init__` and `VmManagerWindow.__init__` each install the character filter for their own field. These are the only two changed filters. `set_clone_name()` owns the suggestion. No computation or scheduling is duplicated.
- Existing helpers and fixtures | Searched all Python modules for validators, name patterns and search filters, including `utils.py` and `common_threads.py`. No shared name validator exists. Keep `test_qubes_app`, `qubes_manager`, `qtbot` and the `MockQube` setup used in `tests/test_backup.py:34-38`. The existing `clone_window` fixture constructs the dialog before the test can register a dotted source.
- `qubesmanager/tests/test_clone_vm.py:214-226` and `qubesmanager/tests/test_qube_manager.py:744-748` | Delete neither test. Both exercise keyboard input and inspect visible text. Neither merely exercises a guard. The search test checks character acceptance, not matching rows.
- `qubesmanager/qube_manager.py:1443-1444` | Search now accepts a literal dot beyond the reported clone symptom. It still uses `setFilterFixedString`. No operators, defaults, existing tests or clone naming rules change. Leave the disabled Settings field alone.

CHOICE: n/a

VERDICT: ship
