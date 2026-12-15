BLOCKING:
- `qubesmanager/qube_manager.py:868` and `qubesmanager/tests/test_qube_manager.py:744-748` | Remove the search validator change and its test. The reported symptom in #10433 is fixed by accepting `.` at `qubesmanager/clone_vm.py:83` alone. Search has independent state and changes which queries users can enter, even when they never clone a qube. | Keep the clone validator change and `test_08_edit_name_with_dot`.

NON-BLOCKING:
- State ownership | `CloneVMDlg.set_clone_name()` at `qubesmanager/clone_vm.py:128-134` generates the suggestion. `CloneVMDlg.__init__()` filters edits at lines 81-85. The only other changed filter is `VmManagerWindow.__init__()` at `qubesmanager/qube_manager.py:866-870`. Neither change adds scheduling or recomputes the suggestion.
- Existing helpers and fixtures | I searched the repository for validators, name patterns, clone callers and search handlers, including `utils.py` and `common_threads.py`. There is no shared name validator. The third pattern at `qubesmanager/settings.py:513` belongs to a disabled field. Keep the existing `test_qubes_app` fixture and the `MockQube` setup used at `qubesmanager/tests/test_backup.py:34-38`. The `clone_window` fixture requires the source qube to exist before it constructs the dialog.
- Test coverage | Neither new test merely exercises a guard. Both send keystrokes and inspect the resulting text. The clone test at `qubesmanager/tests/test_clone_vm.py:214-226` reproduces the reported edit while preserving the dot. Remove the search test for scope alone.
- Other changes | No operators, defaults, existing tests or clone naming rules change. The independent search behavior is the only addition beyond the reported bug.

CHOICE: n/a

VERDICT: shrink
