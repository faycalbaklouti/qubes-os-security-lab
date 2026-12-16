BLOCKING: none

NON-BLOCKING:
- Smallest fix | Allow a literal dot in the two existing editable name validators. The production diff does only that.
- State ownership | `CloneVMDlg.__init__` at `qubesmanager/clone_vm.py:83` and `VmManagerWindow.__init__` at `qubesmanager/qube_manager.py:868` each own their field's input filter. Neither duplicates name generation or search execution.
- Existing helpers and fixtures | I searched for `QRegularExpressionValidator`, the character class, name constants, `set_clone_name`, `do_search` and the pytest fixtures. No shared name validator exists. The tests reuse `test_qubes_app`, `MockQube`, `qubes_manager` and `qtbot`. The third validator belongs to a disabled field at `qubesmanager/settings.py:513-519`.
- Deletions | Keep both hunks and both tests. The [earlier underscore fix](https://github.com/QubesOS/qubes-manager/commit/3f0af4498c17bbabcae64e837e1313c8c4fc001b) also covered search. Neither test merely exercises a guard. The recorded revert run shows the rejected keystrokes at `qubesmanager/tests/test_clone_vm.py:226` and `qubesmanager/tests/test_qube_manager.py:748`.
- Scope | Search now accepts dots, but `qubesmanager/qube_manager.py:1444` still uses fixed-string matching. No operators, defaults, clone naming rules or existing tests change.

CHOICE: n/a
VERDICT: ship
